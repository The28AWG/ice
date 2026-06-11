import 'package:ice/src/agent/ice_agent_bootstrap.dart';
import 'package:ice/src/agent/ice_agent_connectivity.dart';
import 'package:ice/src/agent/ice_agent_data.dart';
import 'package:ice/src/agent/ice_agent_lifecycle.dart';
import 'package:ice/src/agent/ice_agent_restart.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_ta.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/connectivity_checker.dart';
import 'package:ice/src/connectivity/connectivity_rto_tracker.dart';
import 'package:ice/src/connectivity/pending_check_correlation.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/scheduled_check.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/gathering/candidate_gatherer.dart';
import 'package:ice/src/gathering/lite_gatherer.dart';
import 'package:ice/src/keepalive/keepalive_manager.dart';
import 'package:ice/src/keepalive/keepalive_tick.dart';
import 'package:ice/src/transport/data_sender.dart';
import 'package:ice/src/types/candidate.dart';

/// Начальная настройка full ICE: состояние и старт connectivity checks.
///
/// RFC 8445 [§6](https://datatracker.ietf.org/doc/html/rfc8445#section-6).
/// Spec: `docs/spec/sections/6_1_1_role.md`.
/// Tests: `test/spec/rfc_ice_agent_test.dart`.
final class IceAgentBootstrapFacade {
  const IceAgentBootstrapFacade();

  /// Создаёт [IceAgentState] до обмена remote candidates.
  IceAgentState createInitialState(IceAgentConfig config) =>
      createAgentInitialState(config);

  /// Формирует чеклисты и переводит сессию в connectivity checking.
  IceAgentState beginConnectivityChecks({
    required IceAgentState state,
    required Map<String, List<Candidate>> remoteByStream,
  }) => beginAgentConnectivityChecks(
    state: state,
    remoteByStream: remoteByStream,
  );
}

/// ICE restart и повторный gather кандидатов.
///
/// RFC 8445 [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
/// Spec: `docs/spec/sections/9_restart.md`.
/// Tests: `test/spec/rfc_9_restart_test.dart`.
final class IceAgentRestartFacade {
  const IceAgentRestartFacade();

  /// Выполняет ICE restart: новые credentials, сброс пар, сохранение nominated.
  IceAgentRestartResult perform({
    required IceAgentState state,
    IceAgentRestartOptions options = const IceAgentRestartOptions(),
  }) => performAgentRestart(state: state, options: options);

  /// Повторный full gather после restart.
  Future<IceAgentState> regatherCandidates({
    required IceAgentState state,
    required FullGatherInput input,
  }) => regatherFullCandidates(state: state, input: input);

  /// Повторный lite gather после restart.
  IceAgentState regatherLiteCandidates({
    required IceAgentState state,
    required LiteGatherInput input,
  }) => regatherLiteCandidatesAfterRestart(state: state, input: input);

  /// Restart и full regather в одном вызове.
  Future<IceAgentRestartResult> restartAndRegather({
    required IceAgentState state,
    IceAgentRestartOptions options = const IceAgentRestartOptions(),
    required FullGatherInput gatherInput,
  }) => restartAndRegatherFull(
    state: state,
    options: options,
    gatherInput: gatherInput,
  );
}

/// Обработка STUN Binding response на стороне клиента.
///
/// RFC 8445 [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5).
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
final class IceAgentBindingFacade {
  const IceAgentBindingFacade();

  /// Применяет успешный или ошибочный Binding response к состоянию агента.
  IceAgentState applyBindingResponse({
    required IceAgentState state,
    required IceAgentBindingResponseInput input,
  }) => applyAgentBindingResponse(state: state, input: input);

  /// Обрабатывает timeout connectivity check (RTO).
  IceAgentState applyBindingTimeout({
    required IceAgentState state,
    required PendingConnectivityCheck pending,
  }) => applyAgentBindingTimeout(state: state, pending: pending);

  /// Сопоставляет входящий STUN response с in-flight check.
  CorrelatedBindingResponseInput? correlateBindingResponse(
    BindingCorrelationRequest request,
  ) => correlateAgentBindingResponse(request);

  /// Применяет уже сопоставленный Binding response.
  IceAgentState applyCorrelatedBindingResponse({
    required IceAgentState state,
    required CorrelatedBindingResponseInput input,
    ConnectivityRtoTracker? rtoTracker,
  }) => applyAgentCorrelatedBindingResponse(
    state: state,
    input: input,
    rtoTracker: rtoTracker,
  );

  /// Обрабатывает ICMP failure для pending check.
  IceAgentState applyBindingIcmpFailure(AgentBindingIcmpFailureInput input) =>
      applyAgentBindingIcmpFailure(input);
}

/// Обработка входящего STUN Binding request (STUN server role).
///
/// RFC 8445 [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
final class IceAgentIncomingBindingFacade {
  const IceAgentIncomingBindingFacade();

  /// Разбирает Binding request, формирует response и обновляет state.
  IceAgentIncomingBindingResult? handleIncomingBinding({
    required IceAgentState state,
    required IncomingBindingContext context,
    ConnectivityChecker? checker,
    BindingResponseDscpProvider? dscpForResponse,
  }) => handleAgentIncomingBinding(
    state: state,
    context: context,
    checker: checker,
    dscpForResponse: dscpForResponse,
  );
}

/// Планирование connectivity checks, Ta и RTO.
///
/// RFC 8445 [§6.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4),
/// [§14](https://datatracker.ietf.org/doc/html/rfc8445#section-14).
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`, `test/spec/rfc_14_ta_rto_test.dart`.
final class IceAgentSchedulingFacade {
  const IceAgentSchedulingFacade();

  /// Выбирает следующую пару для ordinary scheduled check.
  ScheduledCheck? pickNextConnectivityCheck({required IceAgentState state}) =>
      pickAgentConnectivityCheck(state: state);

  /// Переводит пару в In-Progress и регистрирует in-flight check.
  IceAgentState markConnectivityCheckInProgress({
    required IceAgentState state,
    required ScheduledCheck scheduled,
  }) => markAgentCheckInProgress(state: state, scheduled: scheduled);

  /// Первый connectivity check без ожидания Ta.
  Future<IceAgentCheckOutcome?> runInitialConnectivityCheck(
    AgentConnectivityCheckInput input,
  ) => runAgentInitialConnectivityCheckWithSync(input);

  /// Ordinary check с pacing по Ta.
  Future<IceAgentTaTickResult> runTaConnectivityCheck(
    AgentConnectivityCheckInput input,
  ) => runAgentTaConnectivityCheck(input);

  /// Применяет RTO timeouts ко всем in-flight checks.
  IceAgentState applyRtoTimeouts({
    required IceAgentState state,
    required ConnectivityRtoTracker rtoTracker,
    required DateTime now,
    ConnectivityChecker? checker,
  }) => applyAgentRtoTimeouts(
    state: state,
    rtoTracker: rtoTracker,
    now: now,
    inFlight: checker?.inFlight,
  );
}

/// Выбор пути отправки данных по nominated pair.
///
/// RFC 8445 [§12](https://datatracker.ietf.org/doc/html/rfc8445#section-12).
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
final class IceAgentTransportFacade {
  const IceAgentTransportFacade();

  /// Возвращает [DataSendPath] для stream/component или null если нет пары.
  DataSendPath? resolveDataSendPath({
    required IceAgentState state,
    required String streamId,
    required int componentId,
    Set<String> iceOptions = const {},
  }) => resolveAgentDataSendPath(
    state: state,
    streamId: streamId,
    componentId: componentId,
    iceOptions: iceOptions,
  );
}

/// Жизненный цикл сессии: чеклисты и keepalives.
///
/// RFC 8445 [§6.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.3),
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
final class IceAgentLifecycleFacade {
  const IceAgentLifecycleFacade();

  /// Синхронизирует ICE session state при изменении checklist.
  IceAgentState onChecklistStateChanged({
    required IceAgentState state,
    required ChecklistSet checklistSet,
  }) => onAgentChecklistStateChanged(state: state, checklistSet: checklistSet);

  /// Отправляет STUN keepalives для nominated пар по расписанию.
  KeepaliveTickResult tickKeepalives({
    required IceAgentState state,
    required KeepaliveManager manager,
    required DateTime now,
  }) => tickAgentKeepalives(manager: manager, state: state, now: now);
}
