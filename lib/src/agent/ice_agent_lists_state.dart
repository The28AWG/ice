import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';

/// Checklist, valid list и scheduler full agent (§6).
final class IceAgentListsState {
  const IceAgentListsState({
    required this.checklistSet,
    required this.validListSet,
    required this.schedulerState,
  });

  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final CheckSchedulerState schedulerState;

  Map<String, TriggeredCheckQueue> get triggeredQueues =>
      schedulerState.triggeredQueues;

  IceAgentListsState copyWith({
    ChecklistSet? checklistSet,
    ValidListSet? validListSet,
    CheckSchedulerState? schedulerState,
  }) =>
      IceAgentListsState(
        checklistSet: checklistSet ?? this.checklistSet,
        validListSet: validListSet ?? this.validListSet,
        schedulerState: schedulerState ?? this.schedulerState,
      );
}
