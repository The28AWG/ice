import 'dart:typed_data';

import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/stun_transaction_id.dart';
import 'package:ice/src/types/transport_address.dart';

/// Вход correlated Binding response (§7.2.5).
final class CorrelatedBindingResponseInput {
  const CorrelatedBindingResponseInput({
    required this.pending,
    required this.responsePacket,
    required this.responseSource,
    required this.responseDestination,
    this.remotePassword,
  });

  final PendingConnectivityCheck pending;
  final Uint8List responsePacket;
  final TransportAddress responseSource;
  final TransportAddress responseDestination;
  final String? remotePassword;
}

/// Находит pending check по transaction ID (§7.2.5 R1).
PendingConnectivityCheck? findPendingByTransactionId({
  required Iterable<PendingConnectivityCheck> pendingChecks,
  required Uint8List responsePacket,
}) {
  final txId = extractStunTransactionId(responsePacket);
  if (txId == null) {
    return null;
  }
  for (final pending in pendingChecks) {
    if (stunTransactionIdsEqual(pending.transactionId, txId)) {
      return pending;
    }
  }
  return null;
}

/// Запрос корреляции Binding response (§7.2.5).
final class BindingCorrelationRequest {
  const BindingCorrelationRequest({
    required this.pendingChecks,
    required this.responsePacket,
    required this.responseSource,
    required this.responseDestination,
    this.remotePassword,
  });

  final Iterable<PendingConnectivityCheck> pendingChecks;
  final Uint8List responsePacket;
  final TransportAddress responseSource;
  final TransportAddress responseDestination;
  final String? remotePassword;
}

/// Коррелирует STUN response с pending check (§7.2.5).
CorrelatedBindingResponseInput? correlateBindingResponse(
  BindingCorrelationRequest request,
) {
  final pending = findPendingByTransactionId(
    pendingChecks: request.pendingChecks,
    responsePacket: request.responsePacket,
  );
  if (pending == null) {
    return null;
  }
  return CorrelatedBindingResponseInput(
    pending: pending,
    responsePacket: request.responsePacket,
    responseSource: request.responseSource,
    responseDestination: request.responseDestination,
    remotePassword: request.remotePassword,
  );
}
