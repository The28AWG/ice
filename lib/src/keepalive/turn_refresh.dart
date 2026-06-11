import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/connectivity/stun_wire_finalize.dart';

/// Параметры TURN Refresh request.
///
/// RFC 5766
/// [§7](https://datatracker.ietf.org/doc/html/rfc5766#section-7);
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11)
/// (R10).
final class TurnRefreshRequest {
  /// Создаёт параметры TURN Refresh.
  const TurnRefreshRequest({
    required this.username,
    required this.password,
    this.lifetimeSeconds,
    this.transactionId,
  });

  /// TURN username (long-term credential).
  final String username;

  /// TURN password.
  final String password;

  /// Requested allocation lifetime (seconds).
  final int? lifetimeSeconds;

  /// Optional fixed transaction ID (тесты).
  final Uint8List? transactionId;
}

/// Строит TURN Refresh request с MESSAGE-INTEGRITY и FINGERPRINT.
///
/// RFC 5766
/// [§7](https://datatracker.ietf.org/doc/html/rfc5766#section-7);
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
Uint8List buildTurnRefreshRequest(TurnRefreshRequest request) {
  final txId = request.transactionId ?? _randomTransactionId();
  final attributes = <List<int>>[
    encodeStunAttribute(
      StunAttributeType.username,
      Uint8List.fromList(utf8.encode(request.username)),
    ),
    if (request.lifetimeSeconds != null)
      encodeUint32Attribute(
        StunAttributeType.lifetime,
        request.lifetimeSeconds!,
      ),
  ];

  final builder = BytesBuilder()
    ..add(
      _buildHeader(
        messageLength: _attributesLength(attributes) + 24,
        transactionId: txId,
      ),
    );
  for (final attribute in attributes) {
    builder.add(attribute);
  }
  builder.add(
    encodeStunAttribute(StunAttributeType.messageIntegrity, Uint8List(20)),
  );

  return finalizeStunWithIntegrityAndFingerprint(
    withIntegrityPlaceholder: builder.toBytes(),
    integrityKey: utf8.encode(request.password),
  );
}

/// Проверяет, является ли пакет TURN Refresh request.
///
/// RFC 5766
/// [§7](https://datatracker.ietf.org/doc/html/rfc5766#section-7).
///
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
bool isTurnRefreshRequest(Uint8List message) {
  if (message.length < 2) {
    return false;
  }
  final method = ((message.first & 0x3F) << 8) | message[1];
  return method == StunMethod.refresh &&
      parseStunMessageClass(message.first) == StunClass.request;
}

Uint8List _buildHeader({
  required int messageLength,
  required Uint8List transactionId,
}) {
  final type = buildStunMessageType(
    method: StunMethod.refresh,
    messageClass: StunClass.request,
  );
  return Uint8List.fromList([
    type.first,
    type[1],
    messageLength >> 8,
    messageLength & 0xFF,
    StunMagicCookie.value >> 24,
    (StunMagicCookie.value >> 16) & 0xFF,
    (StunMagicCookie.value >> 8) & 0xFF,
    StunMagicCookie.value & 0xFF,
    ...transactionId,
  ]);
}

int _attributesLength(List<List<int>> attributes) {
  var length = 0;
  for (final attribute in attributes) {
    length += attribute.length;
  }
  return length;
}

Uint8List _randomTransactionId() {
  final random = Random.secure();
  final id = Uint8List(12);
  for (var i = 0; i < id.length; i++) {
    id[i] = random.nextInt(256);
  }
  return id;
}
