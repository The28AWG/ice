import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/agent/role_determination.dart';
import 'package:ice/src/agent/tiebreaker.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/restart/ice_restart_bootstrap.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/ice_session_state.dart';
import 'package:ice/src/types/pair_state.dart';
import 'package:ice/src/types/preserved_selected_pairs.dart';

/// Входные данные ICE restart (§9).
///
/// RFC 8445
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Spec: `docs/spec/sections/9_restart.md`.
/// Tests: `test/spec/rfc_9_restart_test.dart`.
final class IceRestartInput {
  const IceRestartInput({
    required this.streamIds,
    required this.localCredentials,
    required this.localRole,
    required this.tiebreaker,
    required this.localImplementation,
    required this.peerImplementation,
    required this.isInitiator,
    this.newLocalImplementation,
    this.previousSelectedPairs = const {},
    this.checklistSetBeforeRestart,
    this.roleConflictOccurred = false,
    this.peerRequestedRedetermination = false,
  });

  final List<String> streamIds;
  final IceCredentials localCredentials;
  final IceRole localRole;
  final int tiebreaker;
  final IceImplementation localImplementation;
  final IceImplementation peerImplementation;
  final bool isInitiator;
  final IceImplementation? newLocalImplementation;
  final PreservedSelectedPairs previousSelectedPairs;
  final ChecklistSet? checklistSetBeforeRestart;
  final bool roleConflictOccurred;
  final bool peerRequestedRedetermination;
}

/// Результат ICE restart (§9).
///
/// RFC 8445
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Spec: `docs/spec/sections/9_restart.md`.
/// Tests: `test/spec/rfc_9_restart_test.dart`.
final class IceRestartOutcome {
  const IceRestartOutcome({
    required this.newCredentials,
    required this.localRole,
    required this.newTiebreaker,
    required this.checklistSet,
    required this.validListSet,
    required this.triggeredQueues,
    required this.schedulerState,
    required this.preservedSelectedPairs,
    required this.cancelledInProgress,
    required this.sessionState,
  });

  final IceCredentials newCredentials;
  final IceRole localRole;
  final int newTiebreaker;
  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final Map<String, TriggeredCheckQueue> triggeredQueues;
  final CheckSchedulerState schedulerState;
  final PreservedSelectedPairs preservedSelectedPairs;
  final List<CandidatePair> cancelledInProgress;
  final IceSessionState sessionState;
}

/// Считает совпадающие transport-адреса local candidates (§9 R3).
///
/// RFC 8445
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Tests: `test/spec/rfc_9_restart_test.dart`.
int countOverlappingCandidateAddresses({
  required List<Candidate> previous,
  required List<Candidate> next,
}) {
  final keys = <String>{};
  for (final candidate in previous) {
    keys.add(_candidateAddressKey(candidate));
  }
  var overlap = 0;
  for (final candidate in next) {
    if (keys.contains(_candidateAddressKey(candidate))) {
      overlap++;
    }
  }
  return overlap;
}

String _candidateAddressKey(Candidate candidate) =>
    '${candidate.address.host}:${candidate.address.port}:'
    '${candidate.componentId}';

/// Собирает пары In-Progress для отмены транзакций (§9).
///
/// RFC 8445
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Tests: `test/spec/rfc_9_restart_test.dart`.
List<CandidatePair> collectInProgressPairs(ChecklistSet set) {
  final pairs = <CandidatePair>[];
  for (final checklist in set.checklists) {
    for (final pair in checklist.pairs) {
      if (pair.state == PairState.inProgress) {
        pairs.add(pair);
      }
    }
  }
  return pairs;
}

/// Генерирует новые credentials, отличные от предыдущих (§9).
///
/// RFC 8445
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Tests: `test/spec/rfc_9_restart_test.dart`.
IceCredentials rotateIceCredentials(IceCredentials previous) {
  for (var attempt = 0; attempt < 8; attempt++) {
    final next = IceCredentials.generate();
    if (next.usernameFragment != previous.usernameFragment &&
        next.password != previous.password) {
      return next;
    }
  }
  return IceCredentials(
    usernameFragment: '${previous.usernameFragment}x',
    password: '${previous.password}x',
  );
}

/// Сбрасывает ICE state для restart (§9).
///
/// RFC 8445
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Spec: `docs/spec/sections/9_restart.md`.
/// Tests: `test/spec/rfc_9_restart_test.dart`.
IceRestartOutcome performIceRestart(IceRestartInput input) {
  final newCredentials = rotateIceCredentials(input.localCredentials);
  final localRole = resolveRoleOnRestart(
    RoleRestartInput(
      previousRole: input.localRole,
      previousLocal: input.localImplementation,
      newLocal: input.newLocalImplementation ?? input.localImplementation,
      peerImplementation: input.peerImplementation,
      isInitiator: input.isInitiator,
      roleConflictOccurred: input.roleConflictOccurred,
      peerRequestedRedetermination: input.peerRequestedRedetermination,
    ),
  );
  final cancelled = input.checklistSetBeforeRestart == null
      ? const <CandidatePair>[]
      : collectInProgressPairs(input.checklistSetBeforeRestart!);
  final checklistSet = buildEmptyRestartChecklistSet(input.streamIds);
  final schedulerState = buildRestartSchedulerState(
    checklistSet: checklistSet,
    streamIds: input.streamIds,
  );

  return IceRestartOutcome(
    newCredentials: newCredentials,
    localRole: localRole,
    newTiebreaker: generateTiebreaker(),
    checklistSet: checklistSet,
    validListSet: const ValidListSet(),
    triggeredQueues: schedulerState.triggeredQueues,
    schedulerState: schedulerState,
    preservedSelectedPairs: Map<String, Map<int, CandidatePair>>.of(
      input.previousSelectedPairs,
    ),
    cancelledInProgress: cancelled,
    sessionState: computeIceSessionState(checklistSet),
  );
}
