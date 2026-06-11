import 'package:ice/src/gathering/host_gather_filter_policy.dart';
import 'package:ice/src/types/address_family.dart';

/// Loopback MUST NOT быть host candidate.
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1),
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
bool isLoopbackHost(String host) {
  final lower = host.toLowerCase();
  if (lower == '127.0.0.1' || lower == '::1') {
    return true;
  }
  return lower.startsWith('127.');
}

/// IPv4-compatible IPv6 (deprecated) — MUST NOT gather.
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
bool isIpv4CompatibleIpv6(String host) {
  final lower = host.split('%').first.toLowerCase();
  if (!lower.contains(':') || !lower.contains('.')) {
    return false;
  }
  return !lower.startsWith('::ffff:');
}

/// IPv4-mapped IPv6 (`::ffff:`) detection.
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
bool isIpv4MappedIpv6(String host) {
  final lower = host.split('%').first.toLowerCase();
  return lower.startsWith('::ffff:');
}

/// Deprecated site-local unicast fec0::/10 — MUST NOT gather.
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
bool isIpv6SiteLocal(String host) {
  final lower = host.split('%').first.toLowerCase();
  final first = lower.split(':').first;
  if (first.length < 3 || !first.startsWith('fe')) {
    return false;
  }
  final third = first[2];
  return third == 'c' || third == 'd' || third == 'e' || third == 'f';
}

/// Privacy/temporary IPv6 по U/L bit IID (RFC 4941) или явной метке.
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
bool isIpv6PrivacyHost(String host, {Set<String> knownPrivacy = const {}}) {
  if (knownPrivacy.contains(host)) {
    return true;
  }
  if (isIpv6LinkLocal(host) || !host.contains(':')) {
    return false;
  }
  final bytes = _parseIpv6Bytes(host);
  if (bytes == null || _interfaceIdIsTrivial(bytes)) {
    return false;
  }
  return (bytes[8] & 0x02) == 0;
}

bool _interfaceIdIsTrivial(List<int> bytes) {
  for (var i = 8; i < 15; i++) {
    if (bytes[i] != 0) {
      return false;
    }
  }
  return bytes[15] <= 1;
}

/// /64 prefix для правил privacy address tracking (RFC 7721).
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
String? ipv6NetworkPrefix64(String host) {
  final hextets = _expandIpv6Hextets(host.split('%').first.toLowerCase());
  if (hextets == null || hextets.length < 4) {
    return null;
  }
  return '${hextets.first.toRadixString(16)}:'
      '${hextets[1].toRadixString(16)}:'
      '${hextets[2].toRadixString(16)}:'
      '${hextets[3].toRadixString(16)}';
}

/// Проверяет, можно ли включать host address в candidates.
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
bool isGatherableHostAddress(
  String host, {
  HostGatherFilterPolicy policy = const HostGatherFilterPolicy(),
  Set<String> privacyHosts = const {},
}) {
  if (isLoopbackHost(host)) {
    return false;
  }
  if (!host.contains(':')) {
    return true;
  }
  if (isIpv4CompatibleIpv6(host) || isIpv6SiteLocal(host)) {
    return false;
  }
  if (isIpv4MappedIpv6(host) && !policy.ipv6OnlyApp) {
    return false;
  }
  if (isIpv6LinkLocal(host) && privacyHosts.isNotEmpty) {
    return false;
  }
  if (_isTrackingOnPrivacyPrefix(host, privacyHosts)) {
    return false;
  }
  return true;
}

/// Фильтрует host-адреса для gathering по RFC 8445 правилам.
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
List<String> filterGatherableHosts(
  List<String> hosts, {
  HostGatherFilterPolicy policy = const HostGatherFilterPolicy(),
}) {
  final privacyHosts = <String>{};
  for (final host in policy.knownPrivacyAddresses) {
    privacyHosts.add(host);
  }
  for (final host in hosts) {
    if (isIpv6PrivacyHost(host, knownPrivacy: policy.knownPrivacyAddresses)) {
      privacyHosts.add(host);
    }
  }

  final result = <String>[];
  for (final host in hosts) {
    if (isGatherableHostAddress(
      host,
      policy: policy,
      privacyHosts: privacyHosts,
    )) {
      result.add(host);
    }
  }
  return result;
}

bool _isTrackingOnPrivacyPrefix(String host, Set<String> privacyHosts) {
  if (privacyHosts.isEmpty || privacyHosts.contains(host)) {
    return false;
  }
  final prefix = ipv6NetworkPrefix64(host);
  if (prefix == null) {
    return false;
  }
  for (final privacy in privacyHosts) {
    if (ipv6NetworkPrefix64(privacy) == prefix) {
      return true;
    }
  }
  return false;
}

List<int>? _parseIpv6Bytes(String host) {
  final hextets = _expandIpv6Hextets(host.split('%').first.toLowerCase());
  if (hextets == null || hextets.length != 8) {
    return null;
  }
  final bytes = <int>[];
  for (final hextet in hextets) {
    bytes
      ..add((hextet >> 8) & 0xff)
      ..add(hextet & 0xff);
  }
  return bytes;
}

List<int>? _expandIpv6Hextets(String host) {
  if (host.contains('.')) {
    return _expandIpv6WithEmbeddedIpv4(host);
  }
  if (!host.contains('::')) {
    return _parseHextets(host);
  }
  final sides = host.split('::');
  if (sides.length != 2) {
    return null;
  }
  final left = sides.first.isEmpty ? <int>[] : _parseHextets(sides.first);
  final right = sides[1].isEmpty ? <int>[] : _parseHextets(sides[1]);
  if (left == null || right == null) {
    return null;
  }
  final missing = 8 - left.length - right.length;
  if (missing < 0) {
    return null;
  }
  return [...left, ...List.filled(missing, 0), ...right];
}

List<int>? _expandIpv6WithEmbeddedIpv4(String host) {
  final lastColon = host.lastIndexOf(':');
  if (lastColon < 0) {
    return null;
  }
  final colonParts = host.split(':');
  final v4Part = colonParts.last;
  final v4 = _parseIpv4(v4Part);
  if (v4 == null) {
    return null;
  }
  final v6Part = colonParts.sublist(0, colonParts.length - 1).join(':');
  final v6 = _expandIpv6Hextets(v6Part);
  if (v6 == null || v6.length != 6) {
    return null;
  }
  return [...v6, (v4.first << 8) | v4[1], (v4[2] << 8) | v4[3]];
}

List<int>? _parseHextets(String part) {
  if (part.isEmpty) {
    return [];
  }
  final result = <int>[];
  for (final hextet in part.split(':')) {
    if (hextet.isEmpty) {
      return null;
    }
    result.add(int.parse(hextet, radix: 16));
  }
  return result;
}

List<int>? _parseIpv4(String host) {
  final parts = host.split('.');
  if (parts.length != 4) {
    return null;
  }
  final bytes = <int>[];
  for (final part in parts) {
    final value = int.tryParse(part);
    if (value == null || value < 0 || value > 255) {
      return null;
    }
    bytes.add(value);
  }
  return bytes;
}
