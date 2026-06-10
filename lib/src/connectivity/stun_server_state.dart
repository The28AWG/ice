import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/candidate.dart';

/// Состояние STUN server при обработке Binding request (§7.3).
final class StunServerState {
  const StunServerState({
    required this.checklistSet,
    required this.triggeredQueues,
    required this.localCandidates,
    required this.remoteCandidates,
    this.validListSet = const ValidListSet(),
  });

  final ChecklistSet checklistSet;
  final Map<String, TriggeredCheckQueue> triggeredQueues;
  final List<Candidate> localCandidates;
  final List<Candidate> remoteCandidates;
  final ValidListSet validListSet;
}
