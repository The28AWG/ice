import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_succeeded_lookup.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_input.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_prflx.dart';
import 'package:ice/src/connectivity/triggered_check_handler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';

/// Результат schedule triggered check после post-answer Binding (§7.3.1.4).
final class PostAnswerTriggerSchedule {
  const PostAnswerTriggerSchedule({
    required this.checklistSet,
    required this.triggeredPair,
    required this.useCandidateNomination,
    required this.scheduleOutcome,
    required this.cancelledPairs,
  });

  final ChecklistSet checklistSet;
  final CandidatePair triggeredPair;
  final bool useCandidateNomination;
  final TriggeredCheckOutcome scheduleOutcome;
  final List<CandidatePair> cancelledPairs;
}

/// Строит triggered pair и ставит triggered check в очередь (§7.3.1.4).
PostAnswerTriggerSchedule? schedulePostAnswerTriggeredPair({
  required FullPostAnswerBindingInput input,
  required PostAnswerRemoteResult remote,
  required Map<String, TriggeredCheckQueue> triggeredQueues,
}) {
  final triggeredPair = constructTriggeredPair(
    localCandidates: input.state.localCandidates,
    remoteCandidate: remote.remote,
    receivedOn: input.context.receivedOn,
    viaRelay: input.context.viaRelay,
  );
  if (triggeredPair == null) {
    return null;
  }

  final useCandidateNomination = input.parsed.useCandidate &&
      input.localRole == IceRole.controlled &&
      input.context.acceptNomination;
  final outcome = _enqueuePostAnswerTriggeredCheck(
    input: input,
    triggeredPair: triggeredPair,
    triggeredQueues: triggeredQueues,
    useCandidateNomination: useCandidateNomination,
  );

  return PostAnswerTriggerSchedule(
    checklistSet: outcome.checklistSet,
    triggeredPair: triggeredPair,
    useCandidateNomination: useCandidateNomination,
    scheduleOutcome: outcome,
    cancelledPairs: outcome.cancelInProgress ? [triggeredPair] : const [],
  );
}

TriggeredCheckOutcome _enqueuePostAnswerTriggeredCheck({
  required FullPostAnswerBindingInput input,
  required CandidatePair triggeredPair,
  required Map<String, TriggeredCheckQueue> triggeredQueues,
  required bool useCandidateNomination,
}) =>
    scheduleTriggeredCheck(
      TriggeredCheckSchedule(
        checklistSet: input.state.checklistSet,
        streamId: input.context.streamId,
        pair: triggeredPair,
        localRole: input.localRole,
        queue: triggeredQueues[input.context.streamId] ?? TriggeredCheckQueue(),
        pendingControlledNomination: useCandidateNomination &&
            !pairAlreadySucceededInChecklist(
              checklistSet: input.state.checklistSet,
              streamId: input.context.streamId,
              pair: triggeredPair,
            ),
      ),
    );
