import 'package:ice/src/agent/ice_agent_facades.dart';

export 'package:ice/src/agent/ice_agent_bootstrap.dart' show IceAgentConfig;
export 'package:ice/src/agent/ice_agent_facades.dart';

/// Full ICE agent — фасад, делегирует в модули (§6, §9).
///
/// Lite ICE — [LiteIceAgent].
final class IceAgent {
  const IceAgent();

  static const bootstrap = IceAgentBootstrapFacade();
  static const restart = IceAgentRestartFacade();
  static const binding = IceAgentBindingFacade();
  static const incoming = IceAgentIncomingBindingFacade();
  static const scheduling = IceAgentSchedulingFacade();
  static const transport = IceAgentTransportFacade();
  static const lifecycle = IceAgentLifecycleFacade();
}
