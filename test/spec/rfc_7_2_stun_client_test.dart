import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';
import '../fixtures/stun_test_helpers.dart';

// RFC 8445 §7.2 — STUN Client Procedures

void main() {
  test('sendConnectivityCheck sends from base to remote address', () async {
    final local = testCandidate(
      host: '10.0.0.1',
      port: 5000,
      componentId: 1,
      priority: 300,
      foundation: 'l',
      base: TransportAddress(host: '10.0.0.1', port: 4000),
    );
    final remote = testCandidate(
      host: '192.0.2.1',
      port: 5000,
      componentId: 1,
      priority: 300,
      foundation: 'r',
    );
    TransportAddress? from;
    TransportAddress? to;

    final checker = ConnectivityChecker(
      send: (request) async {
        from = request.from;
        to = request.to;
        expect(request.packet.length, greaterThan(20));
        expect(request.dscp, isNull);
      },
    );

    await sendConnectivityCheck(
      checker,
      ConnectivityBindingRequest(
        pair: CandidatePair(local: local, remote: remote),
        localRole: IceRole.controlling,
        localCredentials: const IceCredentials(
          usernameFragment: 'L',
          password: 'pass',
        ),
        remoteCredentials: const IceCredentials(
          usernameFragment: 'R',
          password: 'peer',
        ),
        tiebreaker: 1,
      ),
    );

    expect(from?.host, '10.0.0.1');
    expect(from?.port, 4000);
    expect(to?.host, '192.0.2.1');
    expect(to?.port, 5000);
  });

  test('relay check requests TURN permission first', () async {
    var permissionCalled = false;
    final local = testCandidate(
      host: '10.0.0.1',
      port: 5000,
      componentId: 1,
      priority: 100,
      foundation: 'l',
      type: CandidateType.relayed,
      base: TransportAddress(host: '10.0.0.1', port: 3478),
    );
    final remote = testCandidate(
      host: '192.0.2.1',
      port: 5000,
      componentId: 1,
      priority: 300,
      foundation: 'r',
    );

    final checker = ConnectivityChecker(
      send: noopStunSend,
      createTurnPermission: (relayBase, remoteHost) async {
        permissionCalled = true;
        expect(relayBase.port, 3478);
        expect(remoteHost, '192.0.2.1');
      },
    );

    await sendConnectivityCheck(
      checker,
      ConnectivityBindingRequest(
        pair: CandidatePair(local: local, remote: remote),
        localRole: IceRole.controlling,
        localCredentials: const IceCredentials(
          usernameFragment: 'L',
          password: 'pass',
        ),
        remoteCredentials: const IceCredentials(
          usernameFragment: 'R',
          password: 'peer',
        ),
        tiebreaker: 1,
      ),
    );

    expect(permissionCalled, isTrue);
  });

  group('§7.2.3 Diffserv', () {
    test('dscpForCheck passes marking to send callback', () async {
      final dscp = IceDscpMarking.tryCreate(46)!;
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r',
      );
      final pair = CandidatePair(local: local, remote: remote);
      IceDscpMarking? sentDscp;

      final checker = ConnectivityChecker(
        send: (request) async => sentDscp = request.dscp,
        dscpForCheck: (_) => dscp,
      );

      await sendConnectivityCheck(
        checker,
        ConnectivityBindingRequest(
          pair: pair,
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'pass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
          tiebreaker: 1,
        ),
      );

      expect(sentDscp, dscp);
    });

    test(
      'selectConnectivityCheckDscp picks one when multiple data markings',
      () {
        final markings = [
          IceDscpMarking.tryCreate(46)!,
          IceDscpMarking.tryCreate(34)!,
        ];
        final selected = selectConnectivityCheckDscp(markings);
        expect(selected, markings.first);
      },
    );

    test('selectConnectivityCheckDscp returns null when no markings', () {
      expect(selectConnectivityCheckDscp(const []), isNull);
    });
  });
}
