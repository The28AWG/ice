import 'package:ice/ice.dart';
import 'package:ice_example/demo_logger.dart';
import 'package:ice_example/ice_peer_bootstrap.dart';
import 'package:ice_example/peer_transport.dart';

/// Контекст Ta/RTO loop (≥2 call site: tick + greeting).
final class IcePeerSchedulerContext {
  const IcePeerSchedulerContext({
    required this.scheduler,
    required this.getState,
    required this.setState,
    required this.checker,
    required this.timers,
    required this.logger,
    required this.transport,
    required this.isInitiator,
    required this.onDone,
  });

  final IcePeerSchedulerState scheduler;
  final IceAgentState Function() getState;
  final void Function(IceAgentState state) setState;
  final ConnectivityChecker checker;
  final IcePeerTimers timers;
  final DemoLogger logger;
  final PeerTransport transport;
  final bool isInitiator;
  final void Function() onDone;
}

/// Состояние Ta/RTO tick loop.
final class IcePeerSchedulerState {
  IcePeerSchedulerState({
    required this.checksStarted,
    required this.greetingSent,
  });

  bool checksStarted;
  bool greetingSent;
}
