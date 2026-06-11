import 'package:ice/src/agent/ice_session_failure_policy.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Агрегирует состояние ICE-сессии из checklists (§6.1.3, §8.1.2 R13).
///
/// RFC 8445
/// [§6.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.3),
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Spec: `docs/spec/sections/6_1_3_ice_state.md`.
/// Tests: `test/spec/rfc_6_1_3_ice_state_test.dart`.
IceSessionState computeIceSessionState(
  ChecklistSet set, {
  IceSessionFailurePolicy failurePolicy =
      IceSessionFailurePolicy.continueUnlessAllFailed,
}) {
  if (set.checklists.isEmpty) {
    return IceSessionState.running;
  }

  if (failurePolicy == IceSessionFailurePolicy.failOnAnyChecklistFailed) {
    for (final checklist in set.checklists) {
      if (checklist.state == ChecklistState.failed) {
        return IceSessionState.failed;
      }
    }
  }

  var allCompleted = true;
  var allFailed = true;
  for (final checklist in set.checklists) {
    if (checklist.state != ChecklistState.completed) {
      allCompleted = false;
    }
    if (checklist.state != ChecklistState.failed) {
      allFailed = false;
    }
  }

  if (allCompleted) {
    return IceSessionState.completed;
  }
  if (allFailed) {
    return IceSessionState.failed;
  }
  return IceSessionState.running;
}
