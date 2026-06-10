import 'dart:math';
import 'dart:typed_data';

import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/scheduled_check.dart';
import 'package:ice/src/connectivity/stun_ice_attributes.dart';
import 'package:ice/src/types/candidate_pair.dart';

/// Pending check для корреляции response (§7.2.5).
PendingConnectivityCheck buildPendingConnectivityCheck({
  required ScheduledCheck scheduled,
  required CandidatePair pair,
  required Uint8List transactionId,
}) =>
    PendingConnectivityCheck(
      streamId: scheduled.streamId,
      pair: pair,
      requestSource: pair.local.base,
      requestDestination: pair.remote.address,
      transactionId: transactionId,
      requestPriority: priorityForBindingRequest(pair.local),
      nominate: scheduled.nominate,
      triggeredByUseCandidate: scheduled.triggeredByUseCandidate,
    );

/// Случайный STUN transaction ID (12 байт).
Uint8List randomStunTransactionId() {
  final random = Random.secure();
  final id = Uint8List(12);
  for (var i = 0; i < id.length; i++) {
    id[i] = random.nextInt(256);
  }
  return id;
}
