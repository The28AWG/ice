import 'package:ice/src/connectivity/connectivity_checker_deps.dart';
import 'package:ice/src/connectivity/in_flight_check_registry.dart';
import 'package:ice/src/connectivity/stun_binding_request.dart';
import 'package:ice/src/connectivity/stun_send_request.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/candidate_type.dart';

export 'package:ice/src/connectivity/connectivity_checker_deps.dart';

/// Выполняет connectivity check — Binding от base local к remote (§7.2).
final class ConnectivityChecker {
  factory ConnectivityChecker({
    required StunPacketSender send,
    TurnPermissionCreator? createTurnPermission,
    ConnectivityCheckDscpProvider? dscpForCheck,
    InProgressCheckCancelledHandler? onInProgressCancelled,
    InFlightCheckRegistry? inFlight,
  }) =>
      ConnectivityChecker._(
        deps: ConnectivityCheckerDeps(
          send: send,
          createTurnPermission: createTurnPermission,
          dscpForCheck: dscpForCheck,
          onInProgressCancelled: onInProgressCancelled,
        ),
        inFlight: inFlight,
      );

  ConnectivityChecker._({
    required this.deps,
    InFlightCheckRegistry? inFlight,
  }) : inFlight = inFlight ?? InFlightCheckRegistry();

  final ConnectivityCheckerDeps deps;
  final InFlightCheckRegistry inFlight;
}

/// Отправляет connectivity Binding check (§7.2.4).
Future<void> sendConnectivityCheck(
  ConnectivityChecker checker,
  ConnectivityBindingRequest request,
) async {
  final pair = request.pair;
  if (pair.local.type == CandidateType.relayed) {
    final creator = checker.deps.createTurnPermission;
    if (creator != null) {
      await creator(pair.local.base, pair.remote.address.host);
    }
  }

  final packet = buildConnectivityBindingRequest(request);
  await checker.deps.send(
    StunSendRequest(
      packet: packet,
      from: pair.local.base,
      to: pair.remote.address,
      dscp: checker.deps.dscpForCheck?.call(pair),
    ),
  );
}

/// Cancel in-progress tx: no retransmit, timeout не → Failed (§7.3.1.4).
void cancelInProgressCheck(
  ConnectivityChecker checker, {
  required String streamId,
  required CandidatePair pair,
}) {
  final pending = checker.inFlight.cancelPair(streamId: streamId, pair: pair);
  if (pending == null) {
    return;
  }
  checker.deps.onInProgressCancelled?.call(pending);
}
