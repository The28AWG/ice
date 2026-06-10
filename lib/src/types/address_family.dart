/// Семейство IP-адреса для правил pairing (§6.1.2.2).
enum AddressFamily {
  ipv4,
  ipv6,
}

/// Определяет семейство адреса по строковому представлению.
AddressFamily addressFamily(String host) {
  if (host.contains(':')) {
    return AddressFamily.ipv6;
  }
  return AddressFamily.ipv4;
}

/// IPv6 link-local (§6.1.2.2).
bool isIpv6LinkLocal(String host) => host.toLowerCase().startsWith('fe80:');

/// Проверяет допустимость pairing по IP family (§6.1.2.2).
bool canPairAddresses(String localHost, String remoteHost) {
  if (addressFamily(localHost) != addressFamily(remoteHost)) {
    return false;
  }
  return isIpv6LinkLocal(localHost) == isIpv6LinkLocal(remoteHost);
}
