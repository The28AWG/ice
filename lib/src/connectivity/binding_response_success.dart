import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_state_machine.dart';
import 'package:ice/src/connectivity/binding_response_context.dart';
import 'package:ice/src/connectivity/checklist_valid_state.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/prflx_discovery.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/connectivity/valid_pair.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';

/// Успешный Binding response → valid list + checklist (§7.2.5.3).
BindingResponseOutcome applyBindingSuccess(BindingSuccessContext ctx) {
  final prflxOutcome = _discoverLocalPrflx(ctx);
  final validPair = _constructValidPair(ctx, prflxOutcome.allLocal);
  final target = resolveValidListTarget(
    ValidListTargetQuery(
      set: ctx.checklistSet,
      checkStreamId: ctx.pending.streamId,
      checkPair: ctx.pending.pair,
      validPair: validPair,
      localRole: ctx.localRole,
    ),
  );

  var updatedValid = _addValidPair(ctx.validListSet, target);
  var updatedSet = markPairSucceeded(
    set: ctx.checklistSet,
    streamId: ctx.pending.streamId,
    target: ctx.pending.pair,
  );
  updatedSet = _markMirrorSucceeded(updatedSet, validPair, ctx.pending.pair);

  final nominated = _maybeNominate(ctx, target, updatedValid);
  updatedValid = nominated.validListSet;
  updatedSet = _applyValidListStates(updatedSet, updatedValid);

  return BindingResponseOutcome(
    checklistSet: updatedSet,
    validListSet: updatedValid,
    newLocalCandidates: prflxOutcome.newCandidates,
    nominatedComponent: nominated.component,
  );
}

({List<Candidate> newCandidates, List<Candidate> allLocal}) _discoverLocalPrflx(
  BindingSuccessContext ctx,
) {
  final newCandidates = <Candidate>[];
  final prflx = discoverPeerReflexiveCandidate(
    mappedAddress: ctx.mappedAddress,
    localCandidates: ctx.localCandidates,
    checkLocalCandidate: ctx.pending.pair.local,
    requestPriority: ctx.pending.requestPriority,
  );
  if (prflx != null) {
    newCandidates.add(prflx);
  }
  return (
    newCandidates: newCandidates,
    allLocal: [...ctx.localCandidates, ...newCandidates],
  );
}

CandidatePair _constructValidPair(
  BindingSuccessContext ctx,
  List<Candidate> allLocal,
) {
  final local = resolveLocalCandidateForMapped(
    mappedAddress: ctx.mappedAddress,
    localCandidates: allLocal,
    checkLocalCandidate: ctx.pending.pair.local,
    requestPriority: ctx.pending.requestPriority,
  );
  final remote = remoteCandidateForDestination(
    template: ctx.pending.pair.remote,
    destination: ctx.pending.requestDestination,
  );
  return constructValidPair(localCandidate: local, remoteCandidate: remote);
}

ValidListSet _addValidPair(
  ValidListSet validListSet,
  ({String streamId, CandidatePair pairToAdd}) target,
) {
  final list = validListSet.validListFor(target.streamId);
  return validListSet.withValidList(
    target.streamId,
    list.addPair(target.pairToAdd),
  );
}

ChecklistSet _markMirrorSucceeded(
  ChecklistSet set,
  CandidatePair validPair,
  CandidatePair pendingPair,
) {
  final validInChecklist = findPairInChecklistSet(
    set: set,
    local: validPair.local,
    remote: validPair.remote,
  );
  if (validInChecklist == null ||
      _samePair(validInChecklist.pair, pendingPair)) {
    return set;
  }
  return markPairSucceeded(
    set: set,
    streamId: validInChecklist.streamId,
    target: validInChecklist.pair,
  );
}

({ValidListSet validListSet, NominatedComponentInfo? component}) _maybeNominate(
  BindingSuccessContext ctx,
  ({String streamId, CandidatePair pairToAdd}) target,
  ValidListSet validListSet,
) {
  if (!_shouldNominate(ctx.pending, ctx.localRole)) {
    return (validListSet: validListSet, component: null);
  }
  final updated = _setNominated(validListSet, target.streamId, target.pairToAdd);
  return (
    validListSet: updated,
    component: NominatedComponentInfo(
      streamId: target.streamId,
      componentId: target.pairToAdd.local.componentId,
      validPair: target.pairToAdd,
    ),
  );
}

bool _shouldNominate(PendingConnectivityCheck pending, IceRole localRole) {
  if (localRole == IceRole.controlling && pending.nominate) {
    return true;
  }
  if (localRole == IceRole.controlled && pending.triggeredByUseCandidate) {
    return true;
  }
  return false;
}

ValidListSet _setNominated(
  ValidListSet set,
  String streamId,
  CandidatePair pair,
) {
  final list = set.validListFor(streamId);
  final updated = <CandidatePair>[];
  for (final p in list.pairs) {
    if (p.local == pair.local && p.remote == pair.remote) {
      updated.add(p.copyWith(nominated: true));
    } else {
      updated.add(p);
    }
  }
  return set.withValidList(streamId, list.copyWith(pairs: updated));
}

ChecklistSet _applyValidListStates(ChecklistSet set, ValidListSet validLists) {
  final checklists = <Checklist>[];
  for (final checklist in set.checklists) {
    final validList = validLists.validListFor(checklist.streamId);
    checklists.add(
      applyValidListChecklistState(
        checklist: checklist,
        validList: validList,
      ),
    );
  }
  return ChecklistSet(checklists: checklists);
}

bool _samePair(CandidatePair a, CandidatePair b) =>
    a.local == b.local && a.remote == b.remote;
