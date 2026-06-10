import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §5.3 — Exchanging Candidate Information

void main() {
  group('IceCredentials', () {
    test('generate produces non-empty ufrag and password', () {
      final credentials = IceCredentials.generate();

      expect(credentials.usernameFragment, isNotEmpty);
      expect(credentials.password, isNotEmpty);
      expect(() => credentials.validate(), returnsNormally);
    });

    test('validate rejects empty values', () {
      const credentials = IceCredentials(
        usernameFragment: '',
        password: 'secret',
      );

      expect(
        () => credentials.validate(),
        throwsA(isA<InvalidIceParametersException>()),
      );
    });
  });

  group('IceParameters', () {
    test('validate accepts valid parameters with ice2', () {
      const address = TransportAddress(host: '10.0.0.1', port: 9);
      final params = IceParameters(
        candidates: [
          Candidate(
            address: address,
            type: CandidateType.host,
            priority: 2130706431,
            foundation: Foundation('1'),
            base: address,
            componentId: 1,
          ),
        ],
        implementation: IceImplementation.full,
        credentials: IceCredentials(
          usernameFragment: 'abc',
          password: 'def',
        ),
        options: {IceParameters.ice2Option},
      );

      expect(() => params.validate(), returnsNormally);
      expect(params.supportsIce2, isTrue);
    });

    test('validate rejects invalid component id', () {
      const address = TransportAddress(host: '10.0.0.1', port: 9);
      final params = IceParameters(
        candidates: [
          Candidate(
            address: address,
            type: CandidateType.host,
            priority: 100,
            foundation: Foundation('1'),
            base: address,
            componentId: 0,
          ),
        ],
        implementation: IceImplementation.full,
        credentials: IceCredentials(
          usernameFragment: 'abc',
          password: 'def',
        ),
      );

      expect(
        () => params.validate(),
        throwsA(isA<InvalidIceParametersException>()),
      );
    });
  });

  group('prepareLocalIceParametersForExchange', () {
    test('eliminates redundant before exchange (§5.1.3 + §5.3)', () {
      const base = TransportAddress(host: '10.0.0.1', port: 5000);
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
        base: base,
      );
      final srflx = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 's',
        type: CandidateType.serverReflexive,
        base: base,
      );

      final params = prepareLocalIceParametersForExchange(
        IceExchangePrepareOptions(
          gathered: [host, srflx],
          implementation: IceImplementation.full,
          credentials: const IceCredentials(
            usernameFragment: 'ufrag',
            password: 'pass',
          ),
          options: {IceParameters.ice2Option},
        ),
      );

      expect(params.candidates, [host]);
      expect(() => params.validate(), returnsNormally);
      expect(params.supportsIce2, isTrue);
    });

    test('can skip redundant elimination when already pruned', () {
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
      );

      final params = prepareLocalIceParametersForExchange(
        IceExchangePrepareOptions(
          gathered: [host],
          implementation: IceImplementation.lite,
          credentials: const IceCredentials(
            usernameFragment: 'ufrag',
            password: 'pass',
          ),
          eliminateRedundant: false,
        ),
      );

      expect(params.candidates, [host]);
    });
  });

  group('receive readiness after exchange', () {
    test('host candidate requires address endpoint only', () {
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
      );

      expect(
        requiredReceiveEndpoints([host]),
        {host.address},
      );
    });

    test('relayed candidate requires base and relay address', () {
      final relay = testCandidate(
        host: '192.0.2.10',
        port: 3478,
        componentId: 1,
        priority: 100,
        foundation: 'relay',
        type: CandidateType.relayed,
        base: const TransportAddress(host: '10.0.0.5', port: 50000),
      );

      expect(
        requiredReceiveEndpoints([relay]),
        {relay.address, relay.base},
      );
    });

    test('isReceiveReadyAfterExchange true when all endpoints bound', () {
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
      );

      expect(
        isReceiveReadyAfterExchange(
          localCandidates: [host],
          listeningOn: {host.address},
        ),
        isTrue,
      );
      expect(
        missingReceiveEndpoints(
          localCandidates: [host],
          listeningOn: {host.address},
        ),
        isEmpty,
      );
    });

    test('isReceiveReadyAfterExchange false when listener missing', () {
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
      );

      expect(
        isReceiveReadyAfterExchange(
          localCandidates: [host],
          listeningOn: const {},
        ),
        isFalse,
      );
      expect(
        missingReceiveEndpoints(
          localCandidates: [host],
          listeningOn: const {},
        ),
        [host.address],
      );
    });

    test('accepts STUN and data on each required endpoint', () {
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
      );
      final endpoints = requiredReceiveEndpoints([host]);

      for (final endpoint in endpoints) {
        expect(
          shouldAcceptIncomingDatagram(
            destination: endpoint,
            localCandidates: [host],
          ),
          isTrue,
        );
      }
    });
  });
}
