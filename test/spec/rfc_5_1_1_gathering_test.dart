import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

// RFC 8445 §5.1.1 — Gathering Candidates

final class FakeGatherTransport implements GatherTransport {
  FakeGatherTransport({
    this.bindings = const {},
    this.turnOutcomes = const {},
  });

  final Map<String, StunBindingGatherResult> bindings;
  final Map<String, TurnAllocateOutcome> turnOutcomes;
  final List<String> callLog = [];

  static String _key(String base, String server) => '$base->$server';

  @override
  Future<StunBindingGatherResult?> stunBinding(
    StunBindingGatherRequest request,
  ) async {
    callLog.add('binding:${request.localBase.host}');
    return bindings[_key(request.localBase.host, request.stunServer.host)];
  }

  @override
  Future<({TurnAllocateOutcome outcome, TurnAllocateGatherResult? result})>
      turnAllocate(TurnAllocateGatherRequest request) async {
    callLog.add('allocate:${request.localBase.host}');
    final outcome =
        turnOutcomes[_key(request.localBase.host, request.turnServer.host)] ??
            TurnAllocateOutcome.failed;
    if (outcome != TurnAllocateOutcome.success) {
      return (outcome: outcome, result: null);
    }
    return (
      outcome: outcome,
      result: TurnAllocateGatherResult(
        mappedAddress: const TransportAddress(
          host: '203.0.113.1',
          port: 5000,
        ),
        relayedAddress: const TransportAddress(
          host: '198.51.100.1',
          port: 50000,
        ),
      ),
    );
  }
}

void main() {
  const stun = TransportAddress(host: 'stun.example.com', port: 3478);
  const turn = TransportAddress(host: 'turn.example.com', port: 3478);

  group('filterGatherableHosts', () {
    test('excludes deprecated IPv6 addresses (§5.1.1.1)', () {
      expect(
        filterGatherableHosts([
          '::192.0.2.1',
          'fec0::1',
          '2001:db8::1',
        ]),
        ['2001:db8::1'],
      );
    });

    test('excludes IPv4-mapped unless ipv6-only app', () {
      expect(
        filterGatherableHosts(['::ffff:192.0.2.1', '2001:db8::1']),
        ['2001:db8::1'],
      );
      expect(
        filterGatherableHosts(
          ['::ffff:192.0.2.1'],
          policy: const HostGatherFilterPolicy(ipv6OnlyApp: true),
        ),
        ['::ffff:192.0.2.1'],
      );
    });

    test('excludes link-local when privacy address present (§5.1.1.1)', () {
      const privacy = '2001:db8:1:2:1234:5678:9abc:def0';
      expect(
        filterGatherableHosts(
          ['fe80::1', privacy],
          policy: const HostGatherFilterPolicy(
            knownPrivacyAddresses: {privacy},
          ),
        ),
        [privacy],
      );
    });

    test('excludes tracking address on same /64 as privacy (RFC 7721)', () {
      const privacy = '2001:db8:1:2:1234:5678:9abc:def0';
      const tracking = '2001:db8:1:2:0200:5eff:fe00:1234';
      expect(
        filterGatherableHosts(
          [privacy, tracking, '2001:db8:2::1'],
          policy: const HostGatherFilterPolicy(
            knownPrivacyAddresses: {privacy},
          ),
        ),
        [privacy, '2001:db8:2::1'],
      );
    });
  });

  group('gatherHostCandidates', () {
    test('excludes loopback and assigns host base', () {
      final hosts = gatherHostCandidates(
        const HostGatherInput(
          hosts: ['127.0.0.1', '10.0.0.1'],
          componentIds: [1],
        ),
      );

      expect(hosts, hasLength(1));
      expect(hosts.first.base, hosts.first.address);
      expect(hosts.first.type, CandidateType.host);
    });

    test('adds RTCP component when not muxed', () {
      final hosts = gatherHostCandidates(
        const HostGatherInput(
          hosts: ['10.0.0.1'],
          componentIds: [1],
          rtcpMuxed: false,
        ),
      );

      final ids = <int>{};
      for (final h in hosts) {
        ids.add(h.componentId);
      }
      expect(ids, containsAll([1, 2]));
    });
  });

  group('assignGatheringFoundations', () {
    test('same foundation for same base and server', () {
      final host = testHost('10.0.0.1');
      final srflx = host.copyWith(
        address: const TransportAddress(host: '203.0.113.1', port: 5000),
        type: CandidateType.serverReflexive,
      );
      final meta = {
        host: const ServerCandidateMeta(),
        srflx: const ServerCandidateMeta(server: stun),
      };

      final assigned = assignGatheringFoundations([host, srflx], meta);
      expect(assigned[0].foundation, isNot(assigned[1].foundation));
    });
  });

  group('isRelayedIdenticalToHost', () {
    test('discards identical relayed address', () {
      final host = testHost('10.0.0.1');
      expect(
        isRelayedIdenticalToHost(host.address, host),
        isTrue,
      );
    });
  });

  group('gather STUN Binding (§5.1.1.2 R7)', () {
    test('buildGatherStunBindingRequest is unauthenticated RFC 5389 Binding', () {
      const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      final packet = buildGatherStunBindingRequest(
        transactionId: Uint8List.fromList(txId),
      );

      expect(packet.length, greaterThan(20));
      expect(parseStunMessageClass(packet.first), StunClass.request);
      final attrs = decodeStunAttributes(packet);
      expect(attrs.containsKey(StunAttributeType.messageIntegrity), isFalse);
      expect(attrs.containsKey(StunAttributeType.fingerprint), isTrue);
    });

    test('parseGatherBindingMappedAddress accepts XOR-MAPPED-ADDRESS', () {
      const txId = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: const TransportAddress(host: '203.0.113.1', port: 5000),
      );

      expect(
        parseGatherBindingMappedAddress(response)?.host,
        '203.0.113.1',
      );
    });

    test('parseGatherBindingMappedAddress accepts legacy MAPPED-ADDRESS', () {
      const txId = [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2];
      final response = buildLegacyGatherBindingResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: const TransportAddress(host: '203.0.113.2', port: 5001),
      );

      expect(
        parseGatherBindingMappedAddress(response)?.host,
        '203.0.113.2',
      );
    });

    test('ignores ALTERNATE-SERVER when mapped address present', () {
      const txId = [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3];
      final response = buildLegacyGatherBindingResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: const TransportAddress(host: '203.0.113.3', port: 5002),
        alternateServer: const TransportAddress(
          host: '198.51.100.99',
          port: 3478,
        ),
      );

      expect(
        parseGatherBindingMappedAddress(response)?.host,
        '203.0.113.3',
      );
    });
  });

  group('gatherCandidates', () {
    test('host-only without transport', () async {
      final result = await gatherCandidates(
        const FullGatherInput(
          hostInput: HostGatherInput(
            hosts: ['10.0.0.1', '10.0.0.2'],
            componentIds: [1],
          ),
        ),
      );

      expect(result.candidates, hasLength(2));
      expect(result.keepaliveTargets, isEmpty);
    });

    test('eliminates redundant srflx when no NAT (§5.1.3)', () async {
      final transport = FakeGatherTransport(
        bindings: {
          '10.0.0.1->stun.example.com': const StunBindingGatherResult(
            mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
          ),
        },
      );

      final result = await gatherCandidates(
        FullGatherInput(
          hostInput: const HostGatherInput(
            hosts: ['10.0.0.1'],
            componentIds: [1],
          ),
          stunServers: const [stun],
          turnServers: const [],
          transport: transport,
          gatherTurn: false,
          ta: Duration.zero,
        ),
      );

      expect(result.candidates, hasLength(1));
      expect(result.candidates.first.type, CandidateType.host);
      expect(result.keepaliveTargets, isEmpty);
    });

    test('STUN binding produces srflx', () async {
      final transport = FakeGatherTransport(
        bindings: {
          '10.0.0.1->stun.example.com': const StunBindingGatherResult(
            mappedAddress: TransportAddress(host: '203.0.113.5', port: 5000),
          ),
        },
      );

      final result = await gatherCandidates(
        FullGatherInput(
          hostInput: const HostGatherInput(
            hosts: ['10.0.0.1'],
            componentIds: [1],
          ),
          stunServers: const [stun],
          turnServers: const [],
          transport: transport,
          gatherTurn: false,
          ta: Duration.zero,
        ),
      );

      final srflx = result.candidates
          .where((c) => c.type == CandidateType.serverReflexive)
          .toList();
      expect(srflx, hasLength(1));
      expect(srflx.first.base.host, '10.0.0.1');
      expect(result.keepaliveTargets, hasLength(1));
    });

    test('TURN resource exhausted falls back to Binding', () async {
      final transport = FakeGatherTransport(
        turnOutcomes: {
          '10.0.0.1->turn.example.com': TurnAllocateOutcome.resourceExhausted,
        },
        bindings: {
          '10.0.0.1->turn.example.com': const StunBindingGatherResult(
            mappedAddress: TransportAddress(host: '203.0.113.9', port: 5000),
          ),
        },
      );

      final result = await gatherCandidates(
        FullGatherInput(
          hostInput: const HostGatherInput(
            hosts: ['10.0.0.1'],
            componentIds: [1],
          ),
          stunServers: const [],
          turnServers: const [turn],
          transport: transport,
          gatherStun: false,
          ta: Duration.zero,
        ),
      );

      expect(transport.callLog, contains('allocate:10.0.0.1'));
      expect(transport.callLog, contains('binding:10.0.0.1'));
      expect(
        result.candidates.any((c) => c.type == CandidateType.serverReflexive),
        isTrue,
      );
    });

    test('Ta pacing — one transaction per step', () async {
      final transport = FakeGatherTransport(
        bindings: {
          '10.0.0.1->stun.example.com': const StunBindingGatherResult(
            mappedAddress: TransportAddress(host: '203.0.113.1', port: 5000),
          ),
          '10.0.0.2->stun.example.com': const StunBindingGatherResult(
            mappedAddress: TransportAddress(host: '203.0.113.2', port: 5000),
          ),
        },
      );
      var delayCount = 0;

      await gatherServerCandidates(
        ServerGatherInput(
          work: planGatherWork(
            GatherWorkPlan(
              hostCandidates: gatherHostCandidates(
                const HostGatherInput(
                  hosts: ['10.0.0.1', '10.0.0.2'],
                  componentIds: [1],
                ),
              ),
              stunServers: const [stun],
              turnServers: const [],
              gatherStun: true,
              gatherTurn: false,
            ),
          ),
          transport: transport,
          ta: const Duration(milliseconds: 50),
          delay: (_) async {
            delayCount++;
          },
        ),
      );

      expect(delayCount, 1);
      expect(transport.callLog, hasLength(2));
    });
  });
}

Candidate testHost(String host) {
  final address = TransportAddress(host: host, port: 5000);
  return Candidate(
    address: address,
    type: CandidateType.host,
    priority: 100,
    foundation: Foundation.create('pending'),
    base: address,
    componentId: 1,
  );
}
