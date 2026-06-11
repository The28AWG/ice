import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/pair_state.dart';

/// Вычисляет checklist state по valid list и terminal pair states.
///
/// RFC 8445
/// [§7.2.5.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.4):
/// Completed когда valid pair per component; Failed когда все terminal без
/// valid pair per component.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
ChecklistState computeChecklistStateFromValidList({
  required Checklist checklist,
  required ValidList validList,
}) {
  final components = <int>{};
  for (final pair in checklist.pairs) {
    components.add(pair.local.componentId);
  }

  var allTerminal = true;
  for (final pair in checklist.pairs) {
    if (pair.state != PairState.failed && pair.state != PairState.succeeded) {
      allTerminal = false;
      break;
    }
  }

  var allComponentsValid = true;
  for (final componentId in components) {
    if (!validList.hasValidPairForComponent(componentId)) {
      allComponentsValid = false;
      break;
    }
  }

  if (allComponentsValid) {
    return ChecklistState.completed;
  }

  if (allTerminal && !allComponentsValid) {
    return ChecklistState.failed;
  }

  return checklist.state;
}

/// Применяет §7.2.5.4: обновляет [Checklist.state] по valid list.
///
/// RFC 8445
/// [§7.2.5.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.4).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
Checklist applyValidListChecklistState({
  required Checklist checklist,
  required ValidList validList,
}) => checklist.copyWith(
  state: computeChecklistStateFromValidList(
    checklist: checklist,
    validList: validList,
  ),
);
