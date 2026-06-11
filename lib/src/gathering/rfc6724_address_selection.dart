import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/gathering/rfc6724_local_pref.dart';
import 'package:ice/src/types/address_family.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';

/// RFC 6724 precedence (§2.1, Table 1) как local preference.
///
/// RFC 6724
/// [§2.1](https://datatracker.ietf.org/doc/html/rfc6724#section-2.1);
/// RFC 8445
/// [§8.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.2)
/// (lite-to-lite pair selection).
///
/// Tests: `test/spec/rfc_8_2_lite_concluding_test.dart`.
int rfc6724Precedence(String host) => computeRfc6724LocalPreference(host);

/// RFC 6724 label (§2.1, Table 1) для address comparison.
///
/// RFC 6724
/// [§2.1](https://datatracker.ietf.org/doc/html/rfc6724#section-2.1).
///
/// Tests: `test/spec/rfc_8_2_lite_concluding_test.dart`.
int rfc6724Label(String host) {
  if (addressFamily(host) == AddressFamily.ipv4) {
    return 4;
  }
  return _ipv6Label(host.toLowerCase());
}

/// Сравнивает адреса по default address selection (RFC 6724 §2.1).
///
/// Отрицательный результат — [a] предпочтительнее [b].
///
/// RFC 6724
/// [§2.1](https://datatracker.ietf.org/doc/html/rfc6724#section-2.1);
/// RFC 8445
/// [§8.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.2).
///
/// Spec: `docs/spec/sections/8_2_lite_concluding.md`.
/// Tests: `test/spec/rfc_8_2_lite_concluding_test.dart`.
int compareRfc6724Addresses(String a, String b) {
  final precA = rfc6724Precedence(a);
  final precB = rfc6724Precedence(b);
  if (precA != precB) {
    return precB.compareTo(precA);
  }
  return rfc6724Label(a).compareTo(rfc6724Label(b));
}

/// Выбирает lite-to-lite пару по RFC 6724, затем pair priority.
///
/// RFC 8445
/// [§8.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.2)
/// (R4).
///
/// Spec: `docs/spec/sections/8_2_lite_concluding.md`.
/// Tests: `test/spec/rfc_8_2_lite_concluding_test.dart`.
CandidatePair pickLitePairByRfc6724({
  required List<CandidatePair> pairs,
  required IceRole localRole,
}) {
  var best = pairs.first;
  for (var i = 1; i < pairs.length; i++) {
    final candidate = pairs[i];
    if (_compareLitePairs(candidate, best, localRole) < 0) {
      best = candidate;
    }
  }
  return best;
}

int _compareLitePairs(CandidatePair a, CandidatePair b, IceRole localRole) {
  final remoteCmp = compareRfc6724Addresses(
    a.remote.address.host,
    b.remote.address.host,
  );
  if (remoteCmp != 0) {
    return remoteCmp;
  }
  final localCmp = compareRfc6724Addresses(
    a.local.address.host,
    b.local.address.host,
  );
  if (localCmp != 0) {
    return localCmp;
  }
  final priA = computePairPriorityForRole(
    local: a.local,
    remote: a.remote,
    localRole: localRole,
  );
  final priB = computePairPriorityForRole(
    local: b.local,
    remote: b.remote,
    localRole: localRole,
  );
  return priB.compareTo(priA);
}

int _ipv6Label(String host) {
  if (host == '::1' || host.startsWith('::1:')) {
    return 0;
  }
  if (host.startsWith('::ffff:')) {
    return 4;
  }
  if (host.startsWith('2002:')) {
    return 2;
  }
  if (host.startsWith('2001:db8:')) {
    return 7;
  }
  if (host.startsWith('2001:')) {
    return 6;
  }
  if (_isUniqueLocal(host) || host.startsWith('fe80:')) {
    return 5;
  }
  return 1;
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
