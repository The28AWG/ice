import 'dart:math';
import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_crc32.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/transport_address.dart';

/// Путь отправки STUN keepalive (§11).
final class KeepaliveSendPath {
  const KeepaliveSendPath({
    required this.pair,
    required this.source,
    required this.destination,
    required this.packet,
  });

  final CandidatePair pair;
  final TransportAddress source;
  final TransportAddress destination;
  final Uint8List packet;
}

/// Строит STUN Binding Indication без auth, с FINGERPRINT (§11).
Uint8List buildBindingIndication({Uint8List? transactionId}) {
  final txId = transactionId ?? _randomTransactionId();
  final header = BytesBuilder()
    ..add(
      buildStunMessageType(
        method: StunMethod.binding,
        messageClass: StunClass.indication,
      ),
    )
    ..addByte(0)
    ..addByte(0)
    ..addByte(StunMagicCookie.value >> 24)
    ..addByte((StunMagicCookie.value >> 16) & 0xFF)
    ..addByte((StunMagicCookie.value >> 8) & 0xFF)
    ..addByte(StunMagicCookie.value & 0xFF)
    ..add(txId);

  final withHeader = header.toBytes();
  final crc = stunCrc32(withHeader) ^ StunFingerprintXor.value;
  final fingerprintBytes = Uint8List(4)
    ..[0] = (crc >> 24) & 0xFF
    ..[1] = (crc >> 16) & 0xFF
    ..[2] = (crc >> 8) & 0xFF
    ..[3] = crc & 0xFF;
  final fingerprintAttr = encodeStunAttribute(
    StunAttributeType.fingerprint,
    fingerprintBytes,
  );

  final message = Uint8List.fromList([...withHeader, ...fingerprintAttr]);
  final bodyLength = message.length - 20;
  message[2] = bodyLength >> 8;
  message[3] = bodyLength & 0xFF;
  return message;
}

/// Проверяет, что пакет — Binding Indication (§11).
bool isBindingIndication(Uint8List message) {
  if (message.length < 20) {
    return false;
  }
  return parseStunMessageClass(message.first) == StunClass.indication;
}

/// Готовит keepalive для пары (§11).
KeepaliveSendPath buildKeepaliveForPair(CandidatePair pair) =>
    KeepaliveSendPath(
      pair: pair,
      source: pair.local.base,
      destination: pair.remote.address,
      packet: buildBindingIndication(),
    );

Uint8List _randomTransactionId() {
  final random = Random.secure();
  final id = Uint8List(12);
  for (var i = 0; i < id.length; i++) {
    id[i] = random.nextInt(256);
  }
  return id;
}
