import 'package:ice/ice.dart';
import 'package:ice_example/ice_peer_bootstrap.dart';
import 'package:ice_example/ice_peer_packets.dart';

/// Контекст создания [IcePeerPacketHandler] (≥2 call site).
final class IcePeerPacketFactoryContext {
  const IcePeerPacketFactoryContext({
    required this.getState,
    required this.setState,
    required this.checker,
    required this.timers,
    required this.onReceived,
  });

  final IceAgentState Function() getState;
  final void Function(IceAgentState next) setState;
  final ConnectivityChecker checker;
  final IcePeerTimers timers;
  final void Function(String text) onReceived;
}

IcePeerPacketHandler createIcePeerPacketHandler(
  IcePeerPacketFactoryContext context,
) =>
    IcePeerPacketHandler(
      checker: context.checker,
      remoteCredentials: context.timers.remoteCredentials,
      onStateChanged: context.setState,
      onAppData: context.onReceived,
      readState: context.getState,
      rtoTracker: context.timers.rtoTracker,
    );
