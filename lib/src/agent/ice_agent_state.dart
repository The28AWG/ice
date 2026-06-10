import 'package:ice/src/agent/ice_agent_lists_state.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/ice_session_state.dart';
import 'package:ice/src/types/preserved_selected_pairs.dart';

/// Снимок состояния full ICE agent (§6, §9).
final class IceAgentState {
  const IceAgentState({
    required this.lists,
    required this.localCredentials,
    required this.localRole,
    required this.tiebreaker,
    required this.localImplementation,
    required this.peerImplementation,
    required this.isInitiator,
    required this.sessionState,
    required this.localCandidates,
    this.remoteCandidatesByStream = const {},
    this.preservedSelectedPairs = const {},
  });

  final IceAgentListsState lists;
  final IceCredentials localCredentials;
  final IceRole localRole;
  final int tiebreaker;
  final IceImplementation localImplementation;
  final IceImplementation peerImplementation;
  final bool isInitiator;
  final IceSessionState sessionState;
  final List<Candidate> localCandidates;
  final Map<String, List<Candidate>> remoteCandidatesByStream;
  final PreservedSelectedPairs preservedSelectedPairs;

  IceAgentState copyWith({
    IceAgentListsState? lists,
    IceCredentials? localCredentials,
    IceRole? localRole,
    int? tiebreaker,
    IceImplementation? localImplementation,
    IceImplementation? peerImplementation,
    bool? isInitiator,
    IceSessionState? sessionState,
    List<Candidate>? localCandidates,
    Map<String, List<Candidate>>? remoteCandidatesByStream,
    PreservedSelectedPairs? preservedSelectedPairs,
  }) =>
      IceAgentState(
        lists: lists ?? this.lists,
        localCredentials: localCredentials ?? this.localCredentials,
        localRole: localRole ?? this.localRole,
        tiebreaker: tiebreaker ?? this.tiebreaker,
        localImplementation: localImplementation ?? this.localImplementation,
        peerImplementation: peerImplementation ?? this.peerImplementation,
        isInitiator: isInitiator ?? this.isInitiator,
        sessionState: sessionState ?? this.sessionState,
        localCandidates: localCandidates ?? this.localCandidates,
        remoteCandidatesByStream:
            remoteCandidatesByStream ?? this.remoteCandidatesByStream,
        preservedSelectedPairs:
            preservedSelectedPairs ?? this.preservedSelectedPairs,
      );
}
