import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_state_machine.dart';
import 'package:ice/src/connectivity/address_symmetry.dart';
import 'package:ice/src/connectivity/binding_response_context.dart';
import 'package:ice/src/connectivity/binding_response_success.dart';
import 'package:ice/src/connectivity/checklist_valid_state.dart';
import 'package:ice/src/connectivity/icmp_failure.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/role_conflict.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_message_integrity.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/connectivity/stun_transaction_id.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/checklist_state.dart';

export 'package:ice/src/connectivity/binding_response_context.dart';

/// Контекст hard ICMP failure на connectivity check.
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
final class BindingIcmpFailureContext {
  const BindingIcmpFailureContext({
    required this.pending,
    required this.checklistSet,
    required this.validListSet,
    required this.icmp,
    this.processIcmpErrors = true,
  });

  final PendingConnectivityCheck pending;
  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final ConnectivityIcmpError icmp;
  final bool processIcmpErrors;
}

/// Обрабатывает hard ICMP error: pair Failed при совпадении embedded UDP.
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
BindingResponseOutcome handleBindingIcmpFailure(BindingIcmpFailureContext ctx) {
  if (!ctx.processIcmpErrors ||
      !validateIcmpErrorForPendingCheck(icmp: ctx.icmp, pending: ctx.pending)) {
    return BindingResponseOutcome(
      checklistSet: ctx.checklistSet,
      validListSet: ctx.validListSet,
    );
  }
  return applyBindingCheckFailure(
    BindingCheckFailureContext(
      pending: ctx.pending,
      checklistSet: ctx.checklistSet,
      validListSet: ctx.validListSet,
      nominationFailure: _isNominationCheck(ctx.pending),
    ),
  );
}

/// Обрабатывает transaction timeout: In-Progress → Failed.
///
/// RFC 8445
/// [§7.2.5.2.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.3).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
BindingResponseOutcome handleBindingTimeout({
  required PendingConnectivityCheck pending,
  required ChecklistSet checklistSet,
  required ValidListSet validListSet,
}) => applyBindingCheckFailure(
  BindingCheckFailureContext(
    pending: pending,
    checklistSet: checklistSet,
    validListSet: validListSet,
    nominationFailure: _isNominationCheck(pending),
  ),
);

/// Обрабатывает STUN Binding response: success, failure или role conflict.
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5);
/// STUN parsing — RFC 5389 / RFC 8445 §16.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
BindingResponseOutcome handleBindingResponse(BindingResponseContext ctx) {
  if (!_transactionMatches(ctx)) {
    return _unchanged(ctx);
  }
  if (!_authValid(ctx)) {
    return _fail(ctx);
  }

  final parsed = parseStunBindingResponse(ctx.responsePacket);
  if (!parsed.isSuccess) {
    return _handleErrorResponse(ctx, parsed.errorCode);
  }
  if (!_responseSymmetric(ctx)) {
    return _fail(ctx);
  }
  final mapped = parsed.mappedAddress;
  if (mapped == null) {
    return _fail(ctx);
  }

  return applyBindingSuccess(
    BindingSuccessContext(
      pending: ctx.pending,
      checklistSet: ctx.checklistSet,
      validListSet: ctx.validListSet,
      localCandidates: ctx.localCandidates,
      localRole: ctx.localRole,
      mappedAddress: mapped,
    ),
  );
}

BindingResponseOutcome _handleErrorResponse(
  BindingResponseContext ctx,
  int? errorCode,
) {
  if (errorCode == StunErrorCode.roleConflict) {
    final conflict = handleRoleConflictResponse(
      pending: ctx.pending,
      checklistSet: ctx.checklistSet,
      localRole: ctx.localRole,
    );
    return BindingResponseOutcome(
      checklistSet: conflict.checklistSet,
      validListSet: ctx.validListSet,
      roleConflict: conflict,
      triggeredPair: conflict.triggeredPair,
      triggeredStreamId: conflict.streamId,
    );
  }
  return _fail(ctx);
}

bool _transactionMatches(BindingResponseContext ctx) => stunTransactionIdsEqual(
  extractStunTransactionId(ctx.responsePacket),
  ctx.pending.transactionId,
);

bool _authValid(BindingResponseContext ctx) {
  final password = ctx.remotePassword;
  if (password == null || password.isEmpty) {
    return true;
  }
  return verifyOutgoingBindingResponseAuth(
    packet: ctx.responsePacket,
    remotePassword: password,
  );
}

bool _responseSymmetric(BindingResponseContext ctx) =>
    isSymmetricTransportAddresses(
      requestSource: ctx.pending.requestSource,
      requestDestination: ctx.pending.requestDestination,
      responseSource: ctx.responseSource,
      responseDestination: ctx.responseDestination,
    );

BindingResponseOutcome _unchanged(BindingResponseContext ctx) =>
    BindingResponseOutcome(
      checklistSet: ctx.checklistSet,
      validListSet: ctx.validListSet,
    );

BindingResponseOutcome _fail(BindingResponseContext ctx) =>
    applyBindingCheckFailure(
      BindingCheckFailureContext(
        pending: ctx.pending,
        checklistSet: ctx.checklistSet,
        validListSet: ctx.validListSet,
        nominationFailure: _isNominationCheck(ctx.pending),
      ),
    );

/// Failure path: pair Failed, valid list cleanup, checklist state update.
///
/// RFC 8445
/// [§7.2.5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
BindingResponseOutcome applyBindingCheckFailure(
  BindingCheckFailureContext ctx,
) {
  var updatedSet = onCheckFailed(
    set: ctx.checklistSet,
    streamId: ctx.pending.streamId,
    target: ctx.pending.pair,
  );
  var updatedValid = ctx.validListSet;

  if (ctx.nominationFailure) {
    updatedValid = _removeFromValidList(updatedValid, ctx.pending);
    updatedSet = _setChecklistFailed(updatedSet, ctx.pending.streamId);
  } else {
    updatedSet = _applyValidListStates(updatedSet, updatedValid);
  }

  return BindingResponseOutcome(
    checklistSet: updatedSet,
    validListSet: updatedValid,
  );
}

bool _isNominationCheck(PendingConnectivityCheck pending) =>
    pending.nominate || pending.triggeredByUseCandidate;

ValidListSet _removeFromValidList(
  ValidListSet set,
  PendingConnectivityCheck pending,
) {
  final list = set.validListFor(pending.streamId);
  return set.withValidList(pending.streamId, list.removePair(pending.pair));
}

ChecklistSet _setChecklistFailed(ChecklistSet set, String streamId) {
  final checklists = <Checklist>[];
  for (final checklist in set.checklists) {
    if (checklist.streamId != streamId) {
      checklists.add(checklist);
      continue;
    }
    checklists.add(checklist.copyWith(state: ChecklistState.failed));
  }
  return ChecklistSet(checklists: checklists);
}

ChecklistSet _applyValidListStates(ChecklistSet set, ValidListSet validLists) {
  final checklists = <Checklist>[];
  for (final checklist in set.checklists) {
    final validList = validLists.validListFor(checklist.streamId);
    checklists.add(
      applyValidListChecklistState(checklist: checklist, validList: validList),
    );
  }
  return ChecklistSet(checklists: checklists);
}
