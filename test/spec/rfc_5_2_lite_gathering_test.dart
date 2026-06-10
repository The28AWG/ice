import 'package:ice/ice.dart';
import 'package:test/test.dart';

// RFC 8445 §5.2 — Lite Gathering

void main() {
  group('filterGatherableHosts', () {
    test('excludes loopback', () {
      expect(
        filterGatherableHosts(['127.0.0.1', '10.0.0.1']),
        ['10.0.0.1'],
      );
    });

    test('excludes link-local when privacy address gathered (§5.1.1.1)', () {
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
  });

  group('selectLiteHostsPerFamily', () {
    test('at most one per IP family', () {
      final selected = selectLiteHostsPerFamily([
        '10.0.0.1',
        '10.0.0.2',
        '2001:db8::1',
        'fe80::1',
      ]);
      expect(selected, hasLength(2));
      expect(selected.any((h) => h.contains(':')), isTrue);
      expect(selected.any((h) => !h.contains(':')), isTrue);
    });
  });

  group('assignLiteFoundations', () {
    test('different foundation per IP', () {
      final foundations = assignLiteFoundations(['10.0.0.1', '10.0.0.2']);
      expect(
        foundations['10.0.0.1']!.value,
        isNot(foundations['10.0.0.2']!.value),
      );
    });
  });

  group('computeRfc6724LocalPreference', () {
    test('global IPv6 precedence 40 (RFC 6724 §2.1)', () {
      expect(computeRfc6724LocalPreference('2400:3200::1'), 40);
    });

    test('ULA precedence 3', () {
      expect(computeRfc6724LocalPreference('fd12:3456:789a:1::1'), 3);
    });

    test('documentation prefix precedence 1', () {
      expect(computeRfc6724LocalPreference('2001:db8::1'), 1);
    });

    test('Teredo prefix 2001::/32 precedence 5', () {
      expect(computeRfc6724LocalPreference('2001:4860::1'), 5);
    });

    test('native IPv4 uses mapped precedence 35', () {
      expect(computeRfc6724LocalPreference('10.0.0.1'), 35);
    });
  });

  group('liteLocalPreferenceForHost', () {
    test('IPv4-only stack uses 65535 (§5.2 R6)', () {
      expect(
        liteLocalPreferenceForHost('10.0.0.1', LiteIpStack.ipv4Only),
        65535,
      );
    });

    test('IPv6-only stack uses RFC 6724 (§5.2 R7)', () {
      expect(
        liteLocalPreferenceForHost('2400:3200::1', LiteIpStack.ipv6Only),
        40,
      );
    });

    test('dual stack IPv6 outranks IPv4 by localPref', () {
      final v4 = liteLocalPreferenceForHost('10.0.0.1', LiteIpStack.dual);
      final v6 = liteLocalPreferenceForHost('2400:3200::1', LiteIpStack.dual);
      expect(v6, greaterThan(v4));
    });
  });

  group('gatherLiteCandidates', () {
    test('produces host candidates with unique priorities', () {
      final result = gatherLiteCandidates(
        LiteGatherInput(
          hosts: ['10.0.0.1', '2001:db8::1'],
          componentIds: [1],
          ipStack: LiteIpStack.dual,
        ),
      );

      expect(result.candidates, hasLength(2));
      expect(result.candidates.first.type, CandidateType.host);
      expect(
        result.candidates.first.priority,
        isNot(result.candidates[1].priority),
      );
      expect(result.defaultCandidates[1], isNotNull);
    });

    test('adds RTCP component when not muxed', () {
      final result = gatherLiteCandidates(
        LiteGatherInput(
          hosts: ['10.0.0.1'],
          componentIds: [1],
          rtcpMuxed: false,
          ipStack: LiteIpStack.ipv4Only,
        ),
      );

      final componentIds = <int>{};
      for (final c in result.candidates) {
        componentIds.add(c.componentId);
      }
      expect(componentIds, containsAll([1, 2]));
    });

    test('type preference 126 for host', () {
      final result = gatherLiteCandidates(
        LiteGatherInput(
          hosts: ['10.0.0.1'],
          componentIds: [1],
        ),
      );
      final hostPref = result.candidates.first.priority >> 24;
      expect(hostPref, 126);
    });

    test('IPv4-only localPref 65535 embedded in priority', () {
      final result = gatherLiteCandidates(
        LiteGatherInput(
          hosts: ['10.0.0.1'],
          componentIds: [1],
          ipStack: LiteIpStack.ipv4Only,
        ),
      );
      expect(_localPref(result.candidates.first.priority), 65535);
    });

    test('dual stack assigns RFC 6724 localPref per address', () {
      final result = gatherLiteCandidates(
        LiteGatherInput(
          hosts: ['10.0.0.1', '2400:3200::1'],
          componentIds: [1],
          ipStack: LiteIpStack.dual,
        ),
      );
      final prefs = <int>[];
      for (final candidate in result.candidates) {
        prefs.add(_localPref(candidate.priority));
      }
      expect(prefs, containsAll([35, 40]));
    });

    test('default prefers IPv6 when preferIpv4Default is false', () {
      final result = gatherLiteCandidates(
        LiteGatherInput(
          hosts: ['10.0.0.1', '2400:3200::1'],
          componentIds: [1],
          ipStack: LiteIpStack.dual,
          preferIpv4Default: false,
        ),
      );
      expect(result.defaultCandidates[1]!.address.host, '2400:3200::1');
    });
  });

  group('gatherLiteCandidatesWithDiscovery', () {
    test('uses hosts from delegate (§5.2)', () async {
      final discovery = _StaticLiteHostDiscovery(['10.0.0.1', '2001:db8::1']);
      final result = await gatherLiteCandidatesWithDiscovery(
        discovery: discovery,
        input: const LiteGatherInput(
          hosts: [],
          componentIds: [1],
          ipStack: LiteIpStack.dual,
        ),
      );

      expect(result.candidates, hasLength(2));
    });
  });

  group('prepareLiteIceParametersForExchange', () {
    test('returns IceParameters and default candidates (§5.2 + §5.3)', () {
      final outcome = prepareLiteIceParametersForExchange(
        const LiteExchangePrepare(
          gatherInput: LiteGatherInput(
            hosts: ['10.0.0.1'],
            componentIds: [1],
          ),
          credentials: IceCredentials(
            usernameFragment: 'lite',
            password: 'secret',
          ),
        ),
      );

      expect(outcome.parameters.implementation, IceImplementation.lite);
      expect(outcome.parameters.candidates, hasLength(1));
      expect(outcome.defaultCandidates[1], isNotNull);
      expect(() => outcome.parameters.validate(), returnsNormally);
    });
  });
}

final class _StaticLiteHostDiscovery implements LiteHostDiscovery {
  const _StaticLiteHostDiscovery(this.hosts);

  final List<String> hosts;

  @override
  Future<List<String>> discoverHosts() async => hosts;
}

int _localPref(int priority) => (priority >> 8) & 0xFFFF;
