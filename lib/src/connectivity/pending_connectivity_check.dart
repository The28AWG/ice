import 'dart:typed_data';

import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/transport_address.dart';

/// Контекст отправленного connectivity check для корреляции ответа (§7.2.5).
final class PendingConnectivityCheck {
  const PendingConnectivityCheck({
    required this.streamId,
    required this.pair,
    required this.requestSource,
    required this.requestDestination,
    required this.transactionId,
    required this.requestPriority,
    this.nominate = false,
    this.triggeredByUseCandidate = false,
  });

  final String streamId;
  final CandidatePair pair;
  final TransportAddress requestSource;
  final TransportAddress requestDestination;
  final Uint8List transactionId;
  final int requestPriority;
  final bool nominate;
  final bool triggeredByUseCandidate;
}
