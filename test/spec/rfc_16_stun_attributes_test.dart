import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §16 — STUN Extensions (wire format)

void main() {
  group('ICE attribute encoding', () {
    test('PRIORITY uint32 BE', () {
      final attrs = buildIceStunAttributes(
        const IceBindingAttributes(
          priority: 0x01020304,
          role: IceRole.controlled,
          tiebreaker: 1,
        ),
      );
      final priorityAttr = attrs.first;
      expect(priorityAttr.first, 0x00);
      expect(priorityAttr[1], StunAttributeType.priority & 0xFF);
      expect(priorityAttr[7], 0x04);
    });

    test('USE-CANDIDATE empty flag', () {
      final attrs = buildIceStunAttributes(
        const IceBindingAttributes(
          priority: 100,
          role: IceRole.controlling,
          tiebreaker: 1,
          nominate: true,
        ),
      );
      final useCandidate = attrs.last;
      expect(useCandidate[1], StunAttributeType.useCandidate & 0xFF);
      expect((useCandidate[2] << 8) | useCandidate[3], 0);
    });

    test('ICE-CONTROLLING uint64 tiebreaker BE', () {
      final attrs = buildIceStunAttributes(
        const IceBindingAttributes(
          priority: 100,
          role: IceRole.controlling,
          tiebreaker: 0x0000000100000002,
        ),
      );
      final controlling = attrs[1];
      expect(controlling[1], StunAttributeType.iceControlling & 0xFF);
      expect(
        decodeUint64(Uint8List.fromList(controlling.sublist(4, 12))),
        0x0000000100000002,
      );
    });
  });

  group('session tiebreaker', () {
    test(
      'same tiebreaker in multiple binding requests per session (§16.1 R5)',
      () {
        const tiebreaker = 0x0000000100000002;
        final transactionId = Uint8List.fromList([
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
        ]);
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
        const credentials = IceCredentials(
          usernameFragment: 'L',
          password: 'pass',
        );
        const remoteCredentials = IceCredentials(
          usernameFragment: 'R',
          password: 'peer',
        );
        final request = ConnectivityBindingRequest(
          pair: CandidatePair(local: local, remote: remote),
          localRole: IceRole.controlling,
          localCredentials: credentials,
          remoteCredentials: remoteCredentials,
          tiebreaker: tiebreaker,
          transactionId: transactionId,
        );

        final first = parseStunBindingRequest(
          buildConnectivityBindingRequest(request),
        );
        final second = parseStunBindingRequest(
          buildConnectivityBindingRequest(request),
        );

        expect(first?.tiebreaker, tiebreaker);
        expect(second?.tiebreaker, tiebreaker);
      },
    );
  });

  group('§16.2 error codes', () {
    test('487 Role Conflict wire format roundtrip', () {
      const txId = [7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7];
      final packet = buildBindingErrorResponse(
        BindingErrorResponse(
          transactionId: Uint8List.fromList(txId),
          errorCode: StunErrorCode.roleConflict,
          password: 'localpass',
          reason: 'Role Conflict',
        ),
      );

      final parsed = parseStunBindingResponse(packet);
      expect(parsed.isSuccess, isFalse);
      expect(parsed.errorCode, StunErrorCode.roleConflict);
      expect(StunErrorCode.roleConflict, 487);
    });
  });

  group('XOR-MAPPED-ADDRESS roundtrip', () {
    test('encode/decode IPv4', () {
      const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      final address = TransportAddress(host: '203.0.113.5', port: 5000);
      final encoded = encodeXorMappedAddress(address, Uint8List.fromList(txId));
      final valueLength = (encoded[2] << 8) | encoded[3];
      final decoded = decodeXorMappedAddress(
        Uint8List.fromList(encoded.sublist(4, valueLength + 4)),
        Uint8List.fromList(txId),
      );
      expect(decoded.host, address.host);
      expect(decoded.port, address.port);
    });

    test('encode/decode IPv6', () {
      const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      final address = TransportAddress(host: '2001:db8::3', port: 5000);
      final encoded = encodeXorMappedAddress(address, Uint8List.fromList(txId));
      final valueLength = (encoded[2] << 8) | encoded[3];
      final decoded = decodeXorMappedAddress(
        Uint8List.fromList(encoded.sublist(4, valueLength + 4)),
        Uint8List.fromList(txId),
      );
      expect(decoded.host, address.host);
      expect(decoded.port, address.port);
    });
  });
}
