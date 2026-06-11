import 'dart:typed_data';

import 'package:ice/src/types/address_family.dart';
import 'package:ice/src/types/transport_address.dart';

/// Парсит IPv6-строку в 8 hextets для STUN address encoding.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15)
/// (MAPPED-ADDRESS / XOR-MAPPED-ADDRESS value layout).
///
/// Spec: `docs/spec/sections/7_1_stun_extensions.md`.
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
List<int> parseIpv6Hextets(String host) {
  final lower = host.toLowerCase();
  if (!lower.contains('::')) {
    return _hextetsFromParts(lower.split(':'));
  }

  final parts = lower.split('::');
  final left = parts.first.isEmpty
      ? <int>[]
      : _hextetsFromParts(parts.first.split(':'));
  final right = parts[1].isEmpty
      ? <int>[]
      : _hextetsFromParts(parts[1].split(':'));
  final zeros = 8 - left.length - right.length;
  final hextets = <int>[...left];
  for (var i = 0; i < zeros; i++) {
    hextets.add(0);
  }
  for (final h in right) {
    hextets.add(h);
  }
  return hextets;
}

List<int> _hextetsFromParts(List<String> parts) {
  final hextets = <int>[];
  for (final part in parts) {
    if (part.isEmpty) {
      continue;
    }
    hextets.add(int.parse(part, radix: 16));
  }
  return hextets;
}

/// Форматирует 8 hextets в каноническую IPv6-строку с `::` compression.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
String formatIpv6Hextets(List<int> hextets) {
  var bestStart = -1;
  var bestLen = 0;
  var start = -1;
  var len = 0;
  for (var i = 0; i < hextets.length; i++) {
    if (hextets[i] == 0) {
      start = start < 0 ? i : start;
      len++;
      if (len > bestLen) {
        bestStart = start;
        bestLen = len;
      }
    } else {
      start = -1;
      len = 0;
    }
  }

  if (bestLen < 2) {
    return hextets.map((h) => h.toRadixString(16)).join(':');
  }

  final before = hextets.sublist(0, bestStart);
  final after = hextets.sublist(bestStart + bestLen);
  final left = before.map((h) => h.toRadixString(16)).join(':');
  final right = after.map((h) => h.toRadixString(16)).join(':');
  if (left.isEmpty && right.isEmpty) {
    return '::';
  }
  if (left.isEmpty) {
    return '::$right';
  }
  if (right.isEmpty) {
    return '$left::';
  }
  return '$left::$right';
}

/// Кодирует STUN MAPPED-ADDRESS attribute value.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Spec: `docs/spec/sections/16_stun_attributes.md`.
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
Uint8List encodeMappedAddressValue(TransportAddress address) {
  if (addressFamily(address.host) == AddressFamily.ipv4) {
    final parts = address.host.split('.');
    return Uint8List.fromList([
      0,
      0x01,
      address.port >> 8,
      address.port & 0xFF,
      int.parse(parts.first),
      int.parse(parts[1]),
      int.parse(parts[2]),
      int.parse(parts[3]),
    ]);
  }

  final hextets = parseIpv6Hextets(address.host);
  final value = Uint8List(20)
    ..[0] = 0
    ..[1] = 0x02
    ..[2] = address.port >> 8
    ..[3] = address.port & 0xFF;
  for (var i = 0; i < 8; i++) {
    value[i * 2 + 4] = hextets[i] >> 8;
    value[i * 2 + 5] = hextets[i] & 0xFF;
  }
  return value;
}

/// Декодирует STUN MAPPED-ADDRESS attribute value.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Spec: `docs/spec/sections/16_stun_attributes.md`.
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
TransportAddress decodeMappedAddressValue(Uint8List value) {
  final port = ((value[2] << 8) | value[3]) & 0xFFFF;
  if (value[1] == 0x01) {
    final host = '${value[4]}.${value[5]}.${value[6]}.${value[7]}';
    return TransportAddress(host: host, port: port);
  }
  if (value[1] == 0x02 && value.length >= 20) {
    final hextets = <int>[];
    for (var i = 0; i < 8; i++) {
      hextets.add((value[i * 2 + 4] << 8) | value[i * 2 + 5]);
    }
    return TransportAddress(host: formatIpv6Hextets(hextets), port: port);
  }
  return TransportAddress(host: '::', port: port);
}

/// XOR-маска для IPv6 XOR-MAPPED-ADDRESS (magic cookie + transaction ID).
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
Uint8List xorMappedAddressMask(int cookie, Uint8List transactionId) {
  final mask = Uint8List(16);
  mask[0] = (cookie >> 24) & 0xFF;
  mask[1] = (cookie >> 16) & 0xFF;
  mask[2] = (cookie >> 8) & 0xFF;
  mask[3] = cookie & 0xFF;
  for (var i = 0; i < 12; i++) {
    mask[i + 4] = transactionId[i];
  }
  return mask;
}
