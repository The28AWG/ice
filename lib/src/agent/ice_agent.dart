import 'package:ice/src/agent/ice_agent_facades.dart';

export 'package:ice/src/agent/ice_agent_bootstrap.dart' show IceAgentConfig;
export 'package:ice/src/agent/ice_agent_facades.dart';

/// Full ICE agent — статический фасад над процедурами RFC 8445.
///
/// RFC 8445 [§6](https://datatracker.ietf.org/doc/html/rfc8445#section-6)
/// (connectivity checks), [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9)
/// (restart). Lite ICE — [LiteIceAgent].
///
/// Spec: `docs/spec/index.md`. Tests: `test/spec/rfc_ice_agent_test.dart`.
///
/// ```dart
/// var state = IceAgent.bootstrap.createInitialState(
///   const IceAgentConfig(
///     streamIds: ['media'],
///     localImplementation: IceImplementation.full,
///     peerImplementation: IceImplementation.full,
///     isInitiator: true,
///     localCandidates: gatheredLocals,
///   ),
/// );
/// state = IceAgent.bootstrap.beginConnectivityChecks(
///   state: state,
///   remoteByStream: {'media': remoteCandidates},
/// );
/// ```
final class IceAgent {
  const IceAgent();

  /// Начальное состояние и старт connectivity checks (§6).
  static const bootstrap = IceAgentBootstrapFacade();

  /// ICE restart и regather (§9).
  static const restart = IceAgentRestartFacade();

  /// Обработка Binding response клиентом (§7.2.5).
  static const binding = IceAgentBindingFacade();

  /// Входящие Binding request — STUN server (§7.3).
  static const incoming = IceAgentIncomingBindingFacade();

  /// Scheduled/triggered checks, Ta, RTO (§6.1.4, §14).
  static const scheduling = IceAgentSchedulingFacade();

  /// Путь отправки данных по nominated pair (§12).
  static const transport = IceAgentTransportFacade();

  /// Checklist sync и keepalives (§6.1.3, §11).
  static const lifecycle = IceAgentLifecycleFacade();
}
