import 'package:ice/src/agent/agent_connectivity_check_input.dart';
import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_connectivity.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/connectivity_check_factory.dart';
import 'package:ice/src/connectivity/connectivity_rto_tracker.dart';
import 'package:ice/src/connectivity/in_flight_check_registry.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/scheduled_check.dart';
import 'package:ice/src/connectivity/ta_rto.dart';
import 'package:ice/src/types/candidate_pair.dart';

export 'package:ice/src/agent/agent_connectivity_check_input.dart';

/// Результат отправки connectivity check через agent (§14).
///
/// RFC 8445
/// [§14](https://datatracker.ietf.org/doc/html/rfc8445#section-14).
final class IceAgentCheckOutcome {
  const IceAgentCheckOutcome({
    required this.state,
    required this.scheduled,
    required this.pending,
  });

  final IceAgentState state;
  final ScheduledCheck scheduled;
  final PendingConnectivityCheck pending;
}

/// Результат Ta tick: check или ожидание pacing (§14.2).
final class IceAgentTaTickResult {
  const IceAgentTaTickResult({
    required this.state,
    this.check,
    this.pacingDelay = Duration.zero,
  });

  final IceAgentState state;
  final IceAgentCheckOutcome? check;
  final Duration pacingDelay;
}

/// Первый check + sync RTO tracker N (§6.1.4.2, §14.3).
///
/// RFC 8445
/// [§14.3](https://datatracker.ietf.org/doc/html/rfc8445#section-14.3).
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
Future<IceAgentCheckOutcome?> runAgentInitialConnectivityCheckWithSync(
  AgentConnectivityCheckInput input,
) {
  syncRtoTrackerTotalChecks(tracker: input.rtoTracker, state: input.state);
  return runAgentInitialConnectivityCheck(input);
}

/// Первый check сразу после init, без ожидания Ta (§6.1.4.2).
///
/// RFC 8445
/// [§14.2](https://datatracker.ietf.org/doc/html/rfc8445#section-14.2).
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
Future<IceAgentCheckOutcome?> runAgentInitialConnectivityCheck(
  AgentConnectivityCheckInput input,
) async {
  final scheduled = pickInitialScheduledCheck(
    state: input.state.schedulerState,
    localRole: input.state.localRole,
  );
  if (scheduled == null) {
    return null;
  }
  return _executeScheduledCheck(input, scheduled);
}

/// Ta tick: следующий scheduled check, если Ta due (§6.1.4.2, §14.2).
///
/// RFC 8445
/// [§14.2](https://datatracker.ietf.org/doc/html/rfc8445#section-14.2).
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
Future<IceAgentTaTickResult> runAgentTaConnectivityCheck(
  AgentConnectivityCheckInput input,
) async {
  if (!input.taTimer.isDue(input.now)) {
    return IceAgentTaTickResult(state: input.state);
  }

  if (input.pacing != null) {
    final delay = input.pacing!.delayUntilAllowed(input.now);
    if (delay > Duration.zero) {
      return IceAgentTaTickResult(state: input.state, pacingDelay: delay);
    }
  }

  final scheduled = pickNextScheduledCheck(
    state: input.state.schedulerState,
    localRole: input.state.localRole,
  );
  if (scheduled == null) {
    input.taTimer.recordTick(input.now);
    return IceAgentTaTickResult(state: input.state);
  }

  final check = await _executeScheduledCheck(input, scheduled);
  return IceAgentTaTickResult(state: check.state, check: check);
}

/// Применяет RTO timeout для expired pending checks (§7.2.5.2.3, §14.3).
IceAgentState applyAgentRtoTimeouts({
  required IceAgentState state,
  required ConnectivityRtoTracker rtoTracker,
  required DateTime now,
  InFlightCheckRegistry? inFlight,
}) {
  var current = state;
  final expired = rtoTracker.collectExpired(now);
  for (final pending in expired) {
    if (inFlight?.isCancelled(pending) ?? false) {
      rtoTracker.remove(pending);
      inFlight!.clear(pending);
      continue;
    }
    current = applyAgentBindingTimeout(state: current, pending: pending);
    rtoTracker.remove(pending);
    inFlight?.clear(pending);
  }
  return current;
}

/// Синхронизирует RTO tracker с checklist set (§14.3).
///
/// RFC 8445
/// [§14.3](https://datatracker.ietf.org/doc/html/rfc8445#section-14.3).
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
void syncRtoTrackerTotalChecks({
  required ConnectivityRtoTracker tracker,
  required IceAgentState state,
}) {
  tracker.totalChecks = countTotalConnectivityChecks(state.checklistSet);
}

Future<IceAgentCheckOutcome> _executeScheduledCheck(
  AgentConnectivityCheckInput input,
  ScheduledCheck scheduled,
) async {
  final pair = _findPair(input.state, scheduled) ?? scheduled.pair;
  final bindingRequest = ConnectivityBindingRequest.fromScheduled(
    scheduled: scheduled,
    pair: pair,
    localRole: input.state.localRole,
    localCredentials: input.state.localCredentials,
    remoteCredentials: input.remoteCredentials,
    tiebreaker: input.state.tiebreaker,
    transactionId: randomStunTransactionId(),
  );

  await performScheduledCheck(
    state: input.state.schedulerState,
    scheduled: scheduled,
    checker: input.checker,
    bindingRequest: bindingRequest,
  );

  final updated = _syncSchedulerState(input.state);
  final pending = buildPendingConnectivityCheck(
    scheduled: scheduled,
    pair: _findPair(updated, scheduled) ?? pair,
    transactionId: bindingRequest.transactionId!,
  );
  _trackExecutedCheck(input: input, updated: updated, pending: pending);

  return IceAgentCheckOutcome(
    state: updated,
    scheduled: scheduled,
    pending: pending,
  );
}

void _trackExecutedCheck({
  required AgentConnectivityCheckInput input,
  required IceAgentState updated,
  required PendingConnectivityCheck pending,
}) {
  input.taTimer.recordTick(input.now);
  input.pacing?.recordTransmit(input.now);
  input.rtoTracker.register(
    pending: pending,
    checklistSet: updated.checklistSet,
    now: input.now,
  );
  input.checker.inFlight.register(pending);
}

IceAgentState _syncSchedulerState(IceAgentState state) {
  final set = state.schedulerState.set;
  return copyAgentState(
    state,
    AgentStateCopy(
      lists: AgentListsCopy(checklistSet: set),
      session: AgentSessionCopy(sessionState: computeIceSessionState(set)),
    ),
  );
}

CandidatePair? _findPair(IceAgentState state, ScheduledCheck scheduled) {
  for (final checklist in state.schedulerState.set.checklists) {
    if (checklist.streamId != scheduled.streamId) {
      continue;
    }
    for (final pair in checklist.pairs) {
      if (pair.local == scheduled.pair.local &&
          pair.remote == scheduled.pair.remote) {
        return pair;
      }
    }
  }
  return null;
}
