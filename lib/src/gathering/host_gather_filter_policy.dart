/// Политика фильтрации host-адресов при gathering (§5.1.1.1).
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class HostGatherFilterPolicy {
  const HostGatherFilterPolicy({
    this.ipv6OnlyApp = false,
    this.knownPrivacyAddresses = const {},
  });

  /// IPv4-mapped IPv6 разрешены только для IPv6-only приложений (§5.1.1.1).
  final bool ipv6OnlyApp;

  /// Явно помеченные privacy/temporary адреса (RFC 7721).
  final Set<String> knownPrivacyAddresses;
}
