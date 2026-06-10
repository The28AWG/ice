import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/connectivity/connectivity_checker.dart';
import 'package:ice/src/connectivity/connectivity_rto_tracker.dart';
import 'package:ice/src/connectivity/global_pacing.dart';
import 'package:ice/src/connectivity/ta_timer.dart';
import 'package:ice/src/types/ice_credentials.dart';

/// Вход scheduled connectivity check (§6.1.4, §14).
final class AgentConnectivityCheckInput {
  const AgentConnectivityCheckInput({
    required this.state,
    required this.checker,
    required this.remoteCredentials,
    required this.taTimer,
    required this.rtoTracker,
    required this.now,
    this.pacing,
  });

  final IceAgentState state;
  final ConnectivityChecker checker;
  final IceCredentials remoteCredentials;
  final TaTimer taTimer;
  final ConnectivityRtoTracker rtoTracker;
  final DateTime now;
  final GlobalPacingLimiter? pacing;
}
