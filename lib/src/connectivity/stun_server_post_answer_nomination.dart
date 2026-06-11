import 'package:ice/src/connectivity/stun_server_post_answer_input.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_triggered.dart';
import 'package:ice/src/connectivity/triggered_check_handler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/nomination/controlled_nomination_scope.dart';
import 'package:ice/src/nomination/server_nomination_handler.dart';
import 'package:ice/src/types/candidate_pair.dart';

/// Controlled nomination после triggered check (§7.3.1.5).
PostAnswerTriggeredResult applyPostAnswerControlledNomination(
  ({
    FullPostAnswerBindingInput input,
    PostAnswerTriggeredResult triggered,
    bool useCandidateNomination,
    TriggeredCheckOutcome scheduleOutcome,
    Map<String, TriggeredCheckQueue> triggeredQueues,
    CandidatePair triggeredPair,
  })
  args,
) {
  final triggered = args.triggered;
  if (!args.useCandidateNomination || !args.scheduleOutcome.nothingToDo) {
    return PostAnswerTriggeredResult(
      checklistSet: triggered.checklistSet,
      validListSet: triggered.validListSet,
      cancelledPairs: triggered.cancelledPairs,
      pendingNomination:
          args.useCandidateNomination && !args.scheduleOutcome.nothingToDo,
    );
  }

  final nominated = applyImmediateControlledNomination(
    ControlledNominationScope(
      checklistSet: triggered.checklistSet,
      validListSet: triggered.validListSet,
      triggeredQueues: args.triggeredQueues,
      streamId: args.input.context.streamId,
    ),
    args.triggeredPair,
  );
  if (nominated == null) return triggered;

  return PostAnswerTriggeredResult(
    checklistSet: nominated.checklistSet,
    validListSet: nominated.validListSet,
    cancelledPairs: [
      ...triggered.cancelledPairs,
      ...nominated.cancelledInProgress,
    ],
  );
}
