import 'dart:convert';
import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §7.1 — STUN Extensions

void main() {
  group('formCheckUsername', () {
    test('remote:local order per §7.2.2', () {
      expect(
        formCheckUsername(
          localUsernameFragment: 'LFRAG',
          remoteUsernameFragment: 'RFRAG',
        ),
        'RFRAG:LFRAG',
      );
    });
  });

  group('buildIceStunAttributes', () {
    test(
      'controlling includes ICE-CONTROLLING and USE-CANDIDATE when nominating',
      () {
        final attrs = buildIceStunAttributes(
          const IceBindingAttributes(
            priority: 1000,
            role: IceRole.controlling,
            tiebreaker: 42,
            nominate: true,
          ),
        );

        final types = attrs.map(_attributeType).toSet();
        expect(types, contains(StunAttributeType.priority));
        expect(types, contains(StunAttributeType.iceControlling));
        expect(types, contains(StunAttributeType.useCandidate));
        expect(types, isNot(contains(StunAttributeType.iceControlled)));
      },
    );

    test('controlled includes ICE-CONTROLLED only', () {
      final attrs = buildIceStunAttributes(
        const IceBindingAttributes(
          priority: 1000,
          role: IceRole.controlled,
          tiebreaker: 42,
        ),
      );

      final types = attrs.map(_attributeType).toSet();
      expect(types, contains(StunAttributeType.iceControlled));
      expect(types, isNot(contains(StunAttributeType.useCandidate)));
      expect(types, isNot(contains(StunAttributeType.iceControlling)));
    });
  });

  group('parseIceBindingAttributes', () {
    test('round-trip decode from Binding request', () {
      const attrs = IceBindingAttributes(
        priority: 2130706431,
        role: IceRole.controlling,
        tiebreaker: 99,
        nominate: true,
      );
      const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: attrs.priority,
        foundation: 'l',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 1000,
        foundation: 'r',
      );
      final packet = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: local, remote: remote),
          localRole: attrs.role,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'secret',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          tiebreaker: attrs.tiebreaker,
          nominate: attrs.nominate,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final parsed = parseStunBindingRequest(packet);
      expect(parsed, isNotNull);
      final decoded = parseIceBindingAttributes(parsed!);
      expect(decoded?.priority, priorityForBindingRequest(local));
      expect(decoded?.role, attrs.role);
      expect(decoded?.tiebreaker, attrs.tiebreaker);
      expect(decoded?.nominate, attrs.nominate);
    });

    test('controlled with USE-CANDIDATE is invalid per R4', () {
      expect(
        isValidIceBindingAttributes(
          const IceBindingAttributes(
            priority: 1000,
            role: IceRole.controlled,
            tiebreaker: 1,
            nominate: true,
          ),
        ),
        isFalse,
      );
    });
  });

  group('buildConnectivityBindingRequest', () {
    test('includes USERNAME, FINGERPRINT and ICE attributes', () {
      const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 2130706431,
        foundation: 'l',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 1000,
        foundation: 'r',
      );
      final packet = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: local, remote: remote),
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'secret',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          tiebreaker: 99,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      expect(packet.length, greaterThan(20));
      final attrs = decodeStunAttributes(packet);
      expect(attrs.containsKey(StunAttributeType.username), isTrue);
      expect(attrs.containsKey(StunAttributeType.priority), isTrue);
      expect(attrs.containsKey(StunAttributeType.iceControlling), isTrue);
      expect(attrs.containsKey(StunAttributeType.messageIntegrity), isTrue);
      expect(attrs.containsKey(StunAttributeType.fingerprint), isTrue);
      expect(utf8.decode(attrs[StunAttributeType.username]!), 'R:L');
    });
  });

  group('§7.2.2 response credentials', () {
    test('verifyOutgoingBindingResponseAuth accepts signed response', () {
      const txId = [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4];
      const password = 'peerpass';
      final packet = buildBindingSuccessResponse(
        BindingSuccessResponse(
          transactionId: Uint8List.fromList(txId),
          mappedAddress: const TransportAddress(
            host: '203.0.113.1',
            port: 5000,
          ),
          password: password,
        ),
      );

      expect(
        verifyOutgoingBindingResponseAuth(
          packet: packet,
          remotePassword: password,
        ),
        isTrue,
      );
    });

    test('verifyOutgoingBindingResponseAuth rejects wrong password', () {
      const txId = [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5];
      final packet = buildBindingSuccessResponse(
        BindingSuccessResponse(
          transactionId: Uint8List.fromList(txId),
          mappedAddress: const TransportAddress(
            host: '203.0.113.1',
            port: 5000,
          ),
          password: 'peerpass',
        ),
      );

      expect(
        verifyOutgoingBindingResponseAuth(
          packet: packet,
          remotePassword: 'wrong',
        ),
        isFalse,
      );
    });
  });
}

int _attributeType(List<int> encoded) => (encoded.first << 8) | encoded[1];
