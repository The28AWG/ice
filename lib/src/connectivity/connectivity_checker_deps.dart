import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/stun_send_request.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_dscp_marking.dart';
import 'package:ice/src/types/transport_address.dart';

/// Отправка STUN-пакета (§7.2.4, §7.2.3).
typedef StunPacketSender = Future<void> Function(StunSendRequest request);

/// DSCP для connectivity check — тот же, что на data (§7.2.3).
typedef ConnectivityCheckDscpProvider = IceDscpMarking? Function(
  CandidatePair pair,
);

/// CreatePermission для relayed local (§7.2.1).
typedef TurnPermissionCreator = Future<void> Function(
  TransportAddress relayBase,
  String remoteHost,
);

/// Callback при cancel in-progress check (§7.3.1.4).
typedef InProgressCheckCancelledHandler = void Function(
  PendingConnectivityCheck pending,
);

/// Зависимости [ConnectivityChecker] (§7.2).
final class ConnectivityCheckerDeps {
  const ConnectivityCheckerDeps({
    required this.send,
    this.createTurnPermission,
    this.dscpForCheck,
    this.onInProgressCancelled,
  });

  final StunPacketSender send;
  final TurnPermissionCreator? createTurnPermission;
  final ConnectivityCheckDscpProvider? dscpForCheck;
  final InProgressCheckCancelledHandler? onInProgressCancelled;
}
