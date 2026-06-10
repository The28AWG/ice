import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_input.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_nomination.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_prflx.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_schedule.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/candidate_pair.dart';

/// Состояние после triggered check / nomination (§7.3.1.4–5).
final class PostAnswerTriggeredResult {
  const PostAnswerTriggeredResult({
    required this.checklistSet,
    required this.validListSet,
    required this.cancelledPairs,
    this.pendingNomination = false,
  });

  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final List<CandidatePair> cancelledPairs;
  final bool pendingNomination;
}

/// Triggered check и controlled nomination (§7.3.1.4–5).
PostAnswerTriggeredResult runPostAnswerTriggeredFlow({
  required FullPostAnswerBindingInput input,
  required PostAnswerRemoteResult remote,
  required Map<String, TriggeredCheckQueue> triggeredQueues,
}) {
  final schedule = schedulePostAnswerTriggeredPair(
    input: input,
    remote: remote,
    triggeredQueues: triggeredQueues,
  );
  if (schedule == null) {
    return PostAnswerTriggeredResult(
      checklistSet: input.state.checklistSet,
      validListSet: input.state.validListSet,
      cancelledPairs: const [],
    );
  }

  return applyPostAnswerControlledNomination(
    (
      input: input,
      triggered: PostAnswerTriggeredResult(
        checklistSet: schedule.checklistSet,
        validListSet: input.state.validListSet,
        cancelledPairs: schedule.cancelledPairs,
      ),
      useCandidateNomination: schedule.useCandidateNomination,
      scheduleOutcome: schedule.scheduleOutcome,
      triggeredQueues: triggeredQueues,
      triggeredPair: schedule.triggeredPair,
    ),
  );
}
