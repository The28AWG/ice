import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/types/checklist_state.dart';

/// Пустой checklist set после restart (§9).
ChecklistSet buildEmptyRestartChecklistSet(List<String> streamIds) {
  final checklists = <Checklist>[];
  for (final streamId in streamIds) {
    checklists.add(
      Checklist(
        streamId: streamId,
        pairs: const [],
        state: ChecklistState.running,
      ),
    );
  }
  return ChecklistSet(checklists: checklists);
}

/// Scheduler state для restart (§9).
CheckSchedulerState buildRestartSchedulerState({
  required ChecklistSet checklistSet,
  required List<String> streamIds,
}) {
  final triggeredQueues = createTriggeredQueues(streamIds);
  return CheckSchedulerState(
    set: checklistSet,
    triggeredQueues: triggeredQueues,
    checklistIndex: 0,
    initialCheckPerformed: false,
  );
}
