import 'package:ice/src/types/address_family.dart';

/// Precedence для native IPv4 в dual-stack (RFC 6724 §2.1, ::ffff:0:0/96).
const int rfc6724Ipv4MappedPrecedence = 35;

/// RFC 6724 precedence как localPref для lite gathering (§5.2 R7).
int computeRfc6724LocalPreference(String host) {
  if (addressFamily(host) == AddressFamily.ipv4) {
    return rfc6724Ipv4MappedPrecedence;
  }
  return _ipv6Precedence(host.toLowerCase());
}

int _ipv6Precedence(String host) {
  if (host == '::1' || host.startsWith('::1:')) {
    return 50;
  }
  if (host.startsWith('::ffff:')) {
    return 35;
  }
  if (host.startsWith('2002:')) {
    return 30;
  }
  if (host.startsWith('2001:db8:')) {
    return 1;
  }
  if (host.startsWith('2001:')) {
    return 5;
  }
  if (_isUniqueLocal(host)) {
    return 3;
  }
  if (host.startsWith('fe80:')) {
    return 3;
  }
  return 40;
}

bool _isUniqueLocal(String host) {
  if (!host.startsWith('fc') && !host.startsWith('fd')) {
    return false;
  }
  final head = host.split(':').first;
  if (head.length < 2) {
    return false;
  }
  final scope = head[1];
  return scope == 'c' || scope == 'd';
}
