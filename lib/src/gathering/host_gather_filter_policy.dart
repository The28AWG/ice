/// Политика фильтрации host-адресов при gathering (§5.1.1.1).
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
