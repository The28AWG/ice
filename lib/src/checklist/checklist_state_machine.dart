import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/pair_state.dart';

/// Вычисляет состояние checklist по состояниям пар и nomination.
///
/// RFC 8445
/// [§6.1.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.1):
/// Running, Failed или Completed.
///
/// Spec: `docs/spec/sections/6_1_2_1_checklist_state.md`.
/// Tests: `test/spec/rfc_6_1_2_1_checklist_state_test.dart`.
ChecklistState computeChecklistState(Checklist checklist) {
  final components = _componentIds(checklist);
  if (components.isEmpty) {
    return ChecklistState.running;
  }

  var allNominated = true;
  for (final componentId in components) {
    if (!_hasNominatedForComponent(checklist, componentId)) {
      allNominated = false;
      break;
    }
  }
  if (allNominated) {
    return ChecklistState.completed;
  }

  var allTerminal = true;
  for (final pair in checklist.pairs) {
    if (pair.state != PairState.failed && pair.state != PairState.succeeded) {
      allTerminal = false;
      break;
    }
  }
  if (!allTerminal) {
    return ChecklistState.running;
  }

  for (final componentId in components) {
    if (_allPairsFailedForComponent(checklist, componentId)) {
      return ChecklistState.failed;
    }
  }

  return ChecklistState.running;
}

Set<int> _componentIds(Checklist checklist) {
  final ids = <int>{};
  for (final pair in checklist.pairs) {
    ids.add(pair.local.componentId);
  }
  return ids;
}

bool _hasNominatedForComponent(Checklist checklist, int componentId) {
  for (final pair in checklist.pairs) {
    if (pair.local.componentId == componentId && pair.nominated) {
      return true;
    }
  }
  return false;
}

bool _allPairsFailedForComponent(Checklist checklist, int componentId) {
  var hasPair = false;
  for (final pair in checklist.pairs) {
    if (pair.local.componentId != componentId) {
      continue;
    }
    hasPair = true;
    if (pair.state != PairState.failed) {
      return false;
    }
  }
  return hasPair;
}

/// Обновляет [Checklist.state] по текущим состояниям пар.
///
/// RFC 8445
/// [§6.1.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.1).
///
/// Spec: `docs/spec/sections/6_1_2_1_checklist_state.md`.
/// Tests: `test/spec/rfc_6_1_2_1_checklist_state_test.dart`.
Checklist updateChecklistState(Checklist checklist) =>
    checklist.copyWith(state: computeChecklistState(checklist));
