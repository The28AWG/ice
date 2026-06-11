/// Семейство IP-адреса для правил pairing и address selection.
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4)
/// (terminology), [§6.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.2)
/// (forming pairs).
///
/// Spec: `docs/spec/sections/4_terminology.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
enum AddressFamily {
  /// IPv4 address family.
  ipv4,

  /// IPv6 address family.
  ipv6,
}

/// Определяет семейство адреса по строковому представлению host.
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4).
///
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
AddressFamily addressFamily(String host) {
  if (host.contains(':')) {
    return AddressFamily.ipv6;
  }
  return AddressFamily.ipv4;
}

/// IPv6 link-local address detection (`fe80::/10`).
///
/// RFC 8445
/// [§6.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.2).
///
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
bool isIpv6LinkLocal(String host) => host.toLowerCase().startsWith('fe80:');

/// Проверяет допустимость pairing по IP family и link-local scope.
///
/// RFC 8445
/// [§6.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.2).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
///
/// ```dart
/// final ok = canPairAddresses('192.0.2.1', '198.51.100.1'); // true
/// ```
bool canPairAddresses(String localHost, String remoteHost) {
  if (addressFamily(localHost) != addressFamily(remoteHost)) {
    return false;
  }
  return isIpv6LinkLocal(localHost) == isIpv6LinkLocal(remoteHost);
}
