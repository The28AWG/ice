import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/ice_session_state.dart';
import 'package:ice/src/types/preserved_selected_pairs.dart';

/// Частичное обновление lists (§6).
final class AgentListsCopy {
  const AgentListsCopy({
    this.checklistSet,
    this.validListSet,
    this.triggeredQueues,
    this.schedulerState,
  });

  final ChecklistSet? checklistSet;
  final ValidListSet? validListSet;
  final Map<String, TriggeredCheckQueue>? triggeredQueues;
  final CheckSchedulerState? schedulerState;
}

/// Частичное обновление session/role (§6, §9).
final class AgentSessionCopy {
  const AgentSessionCopy({
    this.localCredentials,
    this.localRole,
    this.tiebreaker,
    this.localImplementation,
    this.peerImplementation,
    this.isInitiator,
    this.sessionState,
  });

  final IceCredentials? localCredentials;
  final IceRole? localRole;
  final int? tiebreaker;
  final IceImplementation? localImplementation;
  final IceImplementation? peerImplementation;
  final bool? isInitiator;
  final IceSessionState? sessionState;
}

/// Частичное обновление [IceAgentState] (§6, §9).
final class AgentStateCopy {
  const AgentStateCopy({
    this.lists,
    this.session,
    this.localCandidates,
    this.remoteCandidatesByStream,
    this.preservedSelectedPairs,
  });

  final AgentListsCopy? lists;
  final AgentSessionCopy? session;
  final List<Candidate>? localCandidates;
  final Map<String, List<Candidate>>? remoteCandidatesByStream;
  final PreservedSelectedPairs? preservedSelectedPairs;
}
