import 'dart:typed_data';

import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/connectivity/stun_server_request_validate.dart';
import 'package:ice/src/connectivity/stun_server_role_resolution.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/connectivity/triggered_check_handler.dart';
import 'package:ice/src/nomination/lite_ice_conclusion.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/transport_address.dart';

/// Вход lite USE-CANDIDATE на controlled agent.
///
/// RFC 8445
/// [§7.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.2).
///
/// Spec: `docs/spec/sections/7_3_2_lite_server.md`.
final class LiteUseCandidateInput {
  const LiteUseCandidateInput({
    required this.receivedOn,
    required this.sourceAddress,
    required this.streamId,
    required this.requestPriority,
    this.viaRelay = false,
  });

  final TransportAddress receivedOn;
  final TransportAddress sourceAddress;
  final String streamId;
  final int requestPriority;
  final bool viaRelay;
}

/// Результат lite USE-CANDIDATE (nomination + ICE conclusion).
///
/// RFC 8445
/// [§7.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.2),
/// [§8.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.2).
///
/// Spec: `docs/spec/sections/7_3_2_lite_server.md`.
/// Tests: `test/spec/rfc_7_3_2_lite_server_test.dart`.
final class LiteUseCandidateResult {
  const LiteUseCandidateResult({
    required this.state,
    required this.nominatedPair,
    required this.conclusion,
  });

  final StunServerState state;
  final CandidatePair nominatedPair;
  final LiteConclusionOutcome conclusion;
}

/// Проверяет условия обработки lite USE-CANDIDATE.
///
/// RFC 8445
/// [§7.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.2).
///
/// Spec: `docs/spec/sections/7_3_2_lite_server.md`.
/// Tests: `test/spec/rfc_7_3_2_lite_server_test.dart`.
bool shouldHandleLiteUseCandidate({
  required bool useCandidate,
  required bool acceptNomination,
  required bool isControlled,
}) => useCandidate && acceptNomination && isControlled;

/// Обрабатывает USE-CANDIDATE на lite controlled agent.
///
/// RFC 8445
/// [§7.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.2).
///
/// Spec: `docs/spec/sections/7_3_2_lite_server.md`.
/// Tests: `test/spec/rfc_7_3_2_lite_server_test.dart`.
LiteUseCandidateResult? handleLiteUseCandidate({
  required LiteUseCandidateInput input,
  required StunServerState state,
  required List<Candidate> localCandidates,
}) {
  final local = findLocalCandidateForReceived(
    localCandidates: localCandidates,
    receivedOn: input.receivedOn,
    viaRelay: input.viaRelay,
  );
  if (local == null) {
    return null;
  }

  final remote = _buildLiteRemoteCandidate(
    source: input.sourceAddress,
    priority: input.requestPriority,
    componentId: local.componentId,
  );
  final pair = CandidatePair(local: local, remote: remote);
  final conclusion = _concludeLiteUseCandidate(
    state: state,
    input: input,
    pair: pair,
  );

  return LiteUseCandidateResult(
    state: StunServerState(
      checklistSet: conclusion.checklistSet,
      triggeredQueues: state.triggeredQueues,
      localCandidates: state.localCandidates,
      remoteCandidates: state.remoteCandidates,
      validListSet: conclusion.validListSet,
    ),
    nominatedPair: pair.copyWith(nominated: true),
    conclusion: conclusion,
  );
}

LiteConclusionOutcome _concludeLiteUseCandidate({
  required StunServerState state,
  required LiteUseCandidateInput input,
  required CandidatePair pair,
}) {
  final list = state.validListSet.validListFor(input.streamId).addPair(pair);
  final validListSet = state.validListSet.withValidList(input.streamId, list);
  final checklistSet = _ensureChecklist(state.checklistSet, input.streamId);
  return onLiteFullNominationAccepted(
    streamId: input.streamId,
    validListSet: validListSet,
    checklistSet: checklistSet,
    nominatedPair: pair,
  );
}

Candidate _buildLiteRemoteCandidate({
  required TransportAddress source,
  required int priority,
  required int componentId,
}) => Candidate(
  address: source,
  type: CandidateType.host,
  priority: priority,
  foundation: Foundation.create('lite-remote'),
  base: source,
  componentId: componentId,
);

/// Lite USE-CANDIDATE ветка входящего Binding request.
///
/// RFC 8445
/// [§7.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.2).
///
/// Spec: `docs/spec/sections/7_3_2_lite_server.md`.
/// Tests: `test/spec/rfc_7_3_2_lite_server_test.dart`.
StunServerBindingOutcome? tryLiteIncomingBinding(
  StunServerState state,
  ({
    IncomingBindingContext context,
    ParsedBindingRequest parsed,
    ServerBindingAddresses addresses,
    Uint8List responsePacket,
    ServerRoleResolution role,
  })
  work,
) {
  if (work.context.implementation != IceImplementation.lite ||
      !shouldHandleLiteUseCandidate(
        useCandidate: work.parsed.useCandidate,
        acceptNomination: work.context.acceptNomination,
        isControlled: work.role.role == IceRole.controlled,
      )) {
    return null;
  }

  final liteResult = handleLiteUseCandidate(
    input: LiteUseCandidateInput(
      receivedOn: work.context.receivedOn,
      sourceAddress: work.addresses.peerSource,
      streamId: work.context.streamId,
      requestPriority: work.parsed.priority,
      viaRelay: work.context.viaRelay,
    ),
    state: state,
    localCandidates: state.localCandidates,
  );
  return liteResult == null
      ? null
      : _liteBindingOutcome(work: work, liteResult: liteResult);
}

StunServerBindingOutcome _liteBindingOutcome({
  required ({
    IncomingBindingContext context,
    ParsedBindingRequest parsed,
    ServerBindingAddresses addresses,
    Uint8List responsePacket,
    ServerRoleResolution role,
  })
  work,
  required LiteUseCandidateResult liteResult,
}) {
  final role = work.role;
  return StunServerBindingOutcome(
    responsePacket: work.responsePacket,
    state: liteResult.state,
    newLocalRole: role.roleChanged ? role.role : null,
    newTiebreaker: role.roleChanged ? role.tiebreaker : null,
    liteConclusion: liteResult.conclusion,
  );
}

ChecklistSet _ensureChecklist(ChecklistSet set, String streamId) {
  for (final checklist in set.checklists) {
    if (checklist.streamId == streamId) {
      return set;
    }
  }
  return ChecklistSet(
    checklists: [
      ...set.checklists,
      Checklist(
        streamId: streamId,
        pairs: const [],
        state: ChecklistState.running,
      ),
    ],
  );
}
