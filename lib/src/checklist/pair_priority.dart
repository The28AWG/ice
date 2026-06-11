import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';

/// Вычисляет pair priority по приоритетам кандидатов controlling и controlled.
///
/// RFC 8445
/// [§6.1.2.3](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.3):
/// `pair priority = 2^32*MIN(G,D) + 2*MAX(G,D) + (G>D?1:0)`.
///
/// Spec: `docs/spec/sections/6_1_2_3_pair_priority.md`.
/// Tests: `test/spec/rfc_6_1_2_3_pair_priority_test.dart`.
///
/// ```dart
/// final priority = computePairPriority(
///   controllingPriority: 2_130_706_431,
///   controlledPriority: 1_000,
/// );
/// ```
int computePairPriority({
  required int controllingPriority,
  required int controlledPriority,
}) {
  final g = controllingPriority;
  final d = controlledPriority;
  final min = g < d ? g : d;
  final max = g < d ? d : g;
  final gGreater = g > d ? 1 : 0;
  return (min << 32) + (max << 1) + gGreater;
}

/// Вычисляет pair priority, выбирая G/D по [IceRole] локального агента.
///
/// RFC 8445
/// [§6.1.2.3](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.3).
///
/// Tests: `test/spec/rfc_6_1_2_3_pair_priority_test.dart`.
int computePairPriorityForRole({
  required Candidate local,
  required Candidate remote,
  required IceRole localRole,
}) {
  final controlling = localRole == IceRole.controlling ? local : remote;
  final controlled = localRole == IceRole.controlling ? remote : local;
  return computePairPriority(
    controllingPriority: controlling.priority,
    controlledPriority: controlled.priority,
  );
}

/// Сортирует пары по убыванию pair priority.
///
/// RFC 8445
/// [§6.1.2.3](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.3).
/// При равном priority порядок стабилен (сохраняется исходный).
///
/// Tests: `test/spec/rfc_6_1_2_3_pair_priority_test.dart`.
List<CandidatePair> orderPairsByPriority({
  required List<CandidatePair> pairs,
  required IceRole localRole,
}) {
  final indexed = <_IndexedPair>[];
  for (var i = 0; i < pairs.length; i++) {
    final pair = pairs[i];
    indexed.add(
      _IndexedPair(
        pair: pair,
        priority: computePairPriorityForRole(
          local: pair.local,
          remote: pair.remote,
          localRole: localRole,
        ),
        index: i,
      ),
    );
  }
  indexed.sort((a, b) {
    final byPriority = b.priority.compareTo(a.priority);
    if (byPriority != 0) {
      return byPriority;
    }
    return a.index.compareTo(b.index);
  });
  final result = <CandidatePair>[];
  for (final entry in indexed) {
    result.add(entry.pair);
  }
  return result;
}

/// Пересортировывает пары во всех чеклистах после смены роли агента.
///
/// RFC 8445 [§7.2.5.1](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.1)
/// (NOTE: reorder checklist).
///
/// Tests: `test/spec/rfc_7_2_5_1_role_conflict_test.dart`.
ChecklistSet resortChecklistSetForRole({
  required ChecklistSet set,
  required IceRole localRole,
}) {
  final checklists = <Checklist>[];
  for (final checklist in set.checklists) {
    checklists.add(
      checklist.copyWith(
        pairs: orderPairsByPriority(
          pairs: checklist.pairs,
          localRole: localRole,
        ),
      ),
    );
  }
  return ChecklistSet(checklists: checklists);
}

final class _IndexedPair {
  const _IndexedPair({
    required this.pair,
    required this.priority,
    required this.index,
  });

  final CandidatePair pair;
  final int priority;
  final int index;
}
