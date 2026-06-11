import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_input.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_prflx.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_triggered.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';

export 'package:ice/src/connectivity/stun_server_post_answer_input.dart';

/// Post-answer Binding: prflx, triggered checks, nomination (§7.3.1.3–5).
StunServerBindingOutcome handleFullPostAnswerBinding(
  FullPostAnswerBindingInput input,
) {
  final remote = resolvePostAnswerRemote(input);
  final triggered = runPostAnswerTriggeredFlow(
    input: input,
    remote: remote,
    triggeredQueues: input.state.triggeredQueues,
  );

  return StunServerBindingOutcome(
    responsePacket: input.responsePacket,
    state: StunServerState(
      checklistSet: triggered.checklistSet,
      triggeredQueues: input.state.triggeredQueues,
      localCandidates: input.state.localCandidates,
      remoteCandidates: remote.remoteCandidates,
      validListSet: triggered.validListSet,
    ),
    newLocalRole: input.roleChanged ? input.localRole : null,
    newTiebreaker: input.roleChanged ? input.tiebreaker : null,
    newRemoteCandidates: remote.newPrflx != null
        ? [remote.newPrflx!]
        : const [],
    pendingNomination: triggered.pendingNomination,
    cancelledInProgressPairs: triggered.cancelledPairs,
  );
}
