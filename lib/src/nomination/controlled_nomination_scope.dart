import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';

/// Общий контекст controlled nomination (§7.3.1.5, §8.1.2).
final class ControlledNominationScope {
  const ControlledNominationScope({
    required this.checklistSet,
    required this.validListSet,
    required this.triggeredQueues,
    required this.streamId,
  });

  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final Map<String, TriggeredCheckQueue> triggeredQueues;
  final String streamId;
}
