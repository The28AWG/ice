import 'package:ice/src/agent/lite_ice_agent.dart';
import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/stun_server_handler.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/gathering/ice_exchange_prepare.dart';
import 'package:ice/src/nomination/lite_ice_conclusion.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_parameters.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Сессия lite ICE-агента (§6.2).
final class LiteAgentSession {
  const LiteAgentSession({
    required this.isInitiator,
    required this.agentState,
    required this.localCredentials,
    required this.localCandidates,
    required this.validListSet,
    required this.checklistSet,
    required this.remoteCandidatesByStream,
    this.remoteCredentials,
    this.defaultCandidates = const {},
  });

  final bool isInitiator;
  final LiteIceAgentState agentState;
  final IceCredentials localCredentials;
  final List<Candidate> localCandidates;
  final ValidListSet validListSet;
  final ChecklistSet checklistSet;
  final Map<String, List<Candidate>> remoteCandidatesByStream;
  final IceCredentials? remoteCredentials;
  final Map<int, Candidate> defaultCandidates;

  /// Состояние ICE-сессии из agent state (§6.2).
  IceSessionState get sessionState => agentState.sessionState;

  /// Копия с переопределёнными полями.
  LiteAgentSession copyWith({
    bool? isInitiator,
    LiteIceAgentState? agentState,
    IceCredentials? localCredentials,
    List<Candidate>? localCandidates,
    ValidListSet? validListSet,
    ChecklistSet? checklistSet,
    Map<String, List<Candidate>>? remoteCandidatesByStream,
    IceCredentials? remoteCredentials,
    Map<int, Candidate>? defaultCandidates,
  }) => LiteAgentSession(
    isInitiator: isInitiator ?? this.isInitiator,
    agentState: agentState ?? this.agentState,
    localCredentials: localCredentials ?? this.localCredentials,
    localCandidates: localCandidates ?? this.localCandidates,
    validListSet: validListSet ?? this.validListSet,
    checklistSet: checklistSet ?? this.checklistSet,
    remoteCandidatesByStream:
        remoteCandidatesByStream ?? this.remoteCandidatesByStream,
    remoteCredentials: remoteCredentials ?? this.remoteCredentials,
    defaultCandidates: defaultCandidates ?? this.defaultCandidates,
  );
}

/// Результат peer exchange для lite (§6.2).
final class LitePeerExchangeResult {
  const LitePeerExchangeResult({
    required this.session,
    this.liteToLiteConclusion,
  });

  final LiteAgentSession session;
  final LiteConclusionOutcome? liteToLiteConclusion;
}

/// Результат входящего Binding на lite (§7.3.2, §8.2).
final class LiteIncomingBindingResult {
  const LiteIncomingBindingResult({
    required this.session,
    required this.outcome,
  });

  final LiteAgentSession session;
  final StunServerBindingOutcome outcome;
}

/// Создаёт сессию после local gather + exchange prep (§5.2, §5.3).
LiteAgentSession createLiteAgentFromLocalExchange({
  required LiteExchangePrepareResult exchange,
  required bool isInitiator,
  List<String> streamIds = const ['default'],
}) {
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
  return LiteAgentSession(
    isInitiator: isInitiator,
    agentState: const LiteIceAgent().createState(
      isInitiator: isInitiator,
      peerImplementation: IceImplementation.full,
      peerSupportsIce: false,
    ),
    localCredentials: exchange.parameters.credentials,
    localCandidates: exchange.parameters.candidates,
    validListSet: const ValidListSet(),
    checklistSet: ChecklistSet(checklists: checklists),
    remoteCandidatesByStream: const {},
    defaultCandidates: exchange.defaultCandidates,
  );
}

/// Применяет peer exchange; lite+lite controlling → conclude (§6.2, §8.2).
LitePeerExchangeResult beginLitePeerExchange({
  required LiteAgentSession session,
  required String streamId,
  required IceParameters peerParameters,
}) {
  peerParameters.validate();
  final (updated, _, conclusion) = _applyLitePeerExchange(
    session: session,
    streamId: streamId,
    peerParameters: peerParameters,
  );
  return LitePeerExchangeResult(
    session: updated,
    liteToLiteConclusion: conclusion,
  );
}

(LiteAgentSession session, LiteIceAgentState agentState, LiteConclusionOutcome?)
_applyLitePeerExchange({
  required LiteAgentSession session,
  required String streamId,
  required IceParameters peerParameters,
}) {
  const agent = LiteIceAgent();
  final agentState = agent.createStateFromPeerExchange(
    isInitiator: session.isInitiator,
    peerParameters: peerParameters,
  );
  final remoteByStream = Map<String, List<Candidate>>.of(
    session.remoteCandidatesByStream,
  );
  remoteByStream[streamId] = peerParameters.candidates;

  var updated = session.copyWith(
    agentState: agentState,
    remoteCandidatesByStream: remoteByStream,
    remoteCredentials: peerParameters.credentials,
  );

  final conclusion = agent.concludeLiteToLiteIfReady(
    state: agentState,
    streamId: streamId,
    local: session.localCandidates,
    remote: peerParameters.candidates,
  );
  if (conclusion != null) {
    updated = applyLiteConclusionToSession(
      session: updated,
      conclusion: conclusion,
    );
  }
  return (updated, agentState, conclusion);
}

/// Применяет lite conclusion (lite+lite или lite+full nomination) (§8.2).
///
/// RFC 8445
/// [§8.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.2).
/// Tests: `test/spec/rfc_8_2_lite_concluding_test.dart`.
LiteAgentSession applyLiteConclusionToSession({
  required LiteAgentSession session,
  required LiteConclusionOutcome conclusion,
}) => session.copyWith(
  agentState: session.agentState.copyWith(
    sessionState: conclusion.sessionState,
  ),
  validListSet: conclusion.validListSet,
  checklistSet: conclusion.checklistSet,
);

/// Обрабатывает входящий Binding на lite controlled (§7.3.2).
LiteIncomingBindingResult? handleLiteIncomingBinding({
  required LiteAgentSession session,
  required IncomingBindingContext context,
}) {
  final streamIds = <String>[];
  for (final checklist in session.checklistSet.checklists) {
    streamIds.add(checklist.streamId);
  }
  final outcome = handleIncomingBindingRequest(
    context: context,
    state: StunServerState(
      checklistSet: session.checklistSet,
      triggeredQueues: createTriggeredQueues(streamIds),
      localCandidates: session.localCandidates,
      remoteCandidates:
          session.remoteCandidatesByStream[context.streamId] ?? const [],
      validListSet: session.validListSet,
    ),
  );
  if (outcome == null || outcome.liteConclusion == null) {
    return null;
  }
  return LiteIncomingBindingResult(
    session: applyLiteConclusionToSession(
      session: session,
      conclusion: outcome.liteConclusion!,
    ),
    outcome: outcome,
  );
}
