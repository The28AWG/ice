import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_lists_state.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/agent/role_determination.dart';
import 'package:ice/src/agent/tiebreaker.dart';
import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_builder.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Параметры создания full ICE agent до connectivity checks.
///
/// RFC 8445 [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1).
/// Tests: `test/spec/rfc_ice_agent_test.dart`.
final class IceAgentConfig {
  const IceAgentConfig({
    required this.streamIds,
    required this.localImplementation,
    required this.peerImplementation,
    required this.isInitiator,
    this.localCandidates = const [],
    this.credentials,
  });

  final List<String> streamIds;
  final IceImplementation localImplementation;
  final IceImplementation peerImplementation;
  final bool isInitiator;
  final List<Candidate> localCandidates;
  final IceCredentials? credentials;
}

CheckSchedulerState _initialSchedulerState(List<String> streamIds) {
  final checklists = <Checklist>[];
  for (final streamId in streamIds) {
    checklists.add(
      Checklist(
        streamId: streamId,
        pairs: const [],
        state: ChecklistState.running,
      ),
    );
  }
  final checklistSet = ChecklistSet(checklists: checklists);
  return CheckSchedulerState(
    set: checklistSet,
    triggeredQueues: createTriggeredQueues(streamIds),
  );
}

/// Создаёт начальное [IceAgentState] до обмена remote candidates.
///
/// RFC 8445 [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1).
/// Tests: `test/spec/rfc_ice_agent_test.dart`.
IceAgentState createAgentInitialState(IceAgentConfig config) {
  final role = determineInitialRole(
    localImplementation: config.localImplementation,
    peerImplementation: config.peerImplementation,
    isInitiator: config.isInitiator,
  );
  final credentials = config.credentials ?? IceCredentials.generate();
  final schedulerState = _initialSchedulerState(config.streamIds);

  return IceAgentState(
    lists: IceAgentListsState(
      checklistSet: schedulerState.set,
      validListSet: const ValidListSet(),
      schedulerState: schedulerState,
    ),
    localCredentials: credentials,
    localRole: role,
    tiebreaker: generateTiebreaker(),
    localImplementation: config.localImplementation,
    peerImplementation: config.peerImplementation,
    isInitiator: config.isInitiator,
    sessionState: IceSessionState.running,
    localCandidates: List<Candidate>.of(config.localCandidates),
  );
}

/// Строит checklists после получения remote candidates.
///
/// RFC 8445 [§6.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2).
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
IceAgentState beginAgentConnectivityChecks({
  required IceAgentState state,
  required Map<String, List<Candidate>> remoteByStream,
}) {
  final streams = <ChecklistStreamInput>[];
  for (final checklist in state.checklistSet.checklists) {
    final remote = remoteByStream[checklist.streamId] ?? const [];
    streams.add(
      ChecklistStreamInput(
        streamId: checklist.streamId,
        local: state.localCandidates,
        remote: remote,
      ),
    );
  }

  final set = buildChecklistSet(streams: streams, localRole: state.localRole);
  final schedulerState = createCheckSchedulerState(set);
  return copyAgentState(
    state,
    AgentStateCopy(
      lists: AgentListsCopy(
        checklistSet: set,
        schedulerState: schedulerState,
        triggeredQueues: schedulerState.triggeredQueues,
      ),
      session: AgentSessionCopy(sessionState: computeIceSessionState(set)),
      remoteCandidatesByStream: remoteByStream,
    ),
  );
}
