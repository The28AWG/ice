import 'dart:typed_data';

import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/stun_transaction_id.dart';
import 'package:ice/src/types/transport_address.dart';

/// Коррелированный Binding response и matching pending check.
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5) R1.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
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

/// Находит pending check по STUN transaction ID из response.
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5) R1;
/// transaction ID — RFC 5389.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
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

/// Запрос корреляции входящего STUN Binding response.
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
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

/// Коррелирует STUN Binding response с pending connectivity check.
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5) R1.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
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
