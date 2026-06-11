import 'package:ice/src/connectivity/prflx_discovery.dart';
import 'package:ice/src/connectivity/stun_server_post_answer_input.dart';
import 'package:ice/src/connectivity/triggered_check_handler.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';

/// Remote candidate + опциональный prflx (§7.3.1.3).
final class PostAnswerRemoteResult {
  const PostAnswerRemoteResult({
    required this.remoteCandidates,
    required this.remote,
    this.newPrflx,
  });

  final List<Candidate> remoteCandidates;
  final Candidate remote;
  final Candidate? newPrflx;
}

/// Обучает/разрешает remote для post-answer Binding (§7.3.1.3).
PostAnswerRemoteResult resolvePostAnswerRemote(
  FullPostAnswerBindingInput input,
) {
  var remoteCandidates = List<Candidate>.of(input.state.remoteCandidates);
  final localCandidate = findLocalCandidateForReceived(
    localCandidates: input.state.localCandidates,
    receivedOn: input.context.receivedOn,
    viaRelay: input.context.viaRelay,
  );
  final componentId = localCandidate?.componentId ?? 1;

  final prflx = learnRemotePeerReflexiveCandidate(
    RemotePrflxDiscovery(
      sourceAddress: input.peerSource,
      remoteCandidates: remoteCandidates,
      requestPriority: input.parsed.priority,
      componentId: componentId,
      foundationCounter: input.context.foundationCounter,
    ),
  );
  if (prflx != null) {
    remoteCandidates.add(prflx);
  }

  final remote = prflx ?? _fallbackRemote(input, componentId);
  return PostAnswerRemoteResult(
    remoteCandidates: remoteCandidates,
    remote: remote,
    newPrflx: prflx,
  );
}

Candidate _fallbackRemote(FullPostAnswerBindingInput input, int componentId) {
  for (final candidate in input.state.remoteCandidates) {
    if (candidate.address == input.peerSource) {
      return candidate;
    }
  }
  return Candidate(
    address: input.peerSource,
    type: CandidateType.host,
    priority: input.parsed.priority,
    foundation: Foundation.create('unknown'),
    base: input.peerSource,
    componentId: componentId,
  );
}
