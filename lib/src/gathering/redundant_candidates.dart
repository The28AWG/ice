import 'package:ice/src/types/candidate.dart';

/// Удаляет redundant кандидатов (§5.1.3).
///
/// Redundant ⟺ одинаковые transport address и base; остаётся больший priority.
///
/// RFC 8445
/// [§5.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.3).
///
/// Spec: `docs/spec/sections/5_1_3_redundant.md`.
/// Tests: `test/spec/rfc_5_1_3_redundant_test.dart`.
List<Candidate> eliminateRedundantCandidates(List<Candidate> candidates) {
  final sorted = List<Candidate>.of(candidates)
    ..sort((a, b) => b.priority.compareTo(a.priority));

  final result = <Candidate>[];
  for (final candidate in sorted) {
    var redundant = false;
    for (final kept in result) {
      if (_isRedundant(candidate, kept)) {
        redundant = true;
        break;
      }
    }
    if (!redundant) {
      result.add(candidate);
    }
  }
  return result;
}

bool _isRedundant(Candidate a, Candidate b) =>
    a.address == b.address && a.base == b.base;
