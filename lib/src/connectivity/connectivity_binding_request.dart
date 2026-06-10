import 'dart:typed_data';

import 'package:ice/src/connectivity/scheduled_check.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_role.dart';

/// Параметры построения connectivity Binding request (§7.2).
final class ConnectivityBindingRequest {
  const ConnectivityBindingRequest({
    required this.pair,
    required this.localRole,
    required this.localCredentials,
    required this.remoteCredentials,
    required this.tiebreaker,
    this.nominate = false,
    this.transactionId,
  });

  /// Binding request для scheduled check (§7.2.4).
  factory ConnectivityBindingRequest.fromScheduled({
    required ScheduledCheck scheduled,
    required CandidatePair pair,
    required IceRole localRole,
    required IceCredentials localCredentials,
    required IceCredentials remoteCredentials,
    required int tiebreaker,
    required Uint8List transactionId,
  }) =>
      ConnectivityBindingRequest(
        pair: pair,
        localRole: localRole,
        localCredentials: localCredentials,
        remoteCredentials: remoteCredentials,
        tiebreaker: tiebreaker,
        nominate: scheduled.nominate,
        transactionId: transactionId,
      );

  final CandidatePair pair;
  final IceRole localRole;
  final IceCredentials localCredentials;
  final IceCredentials remoteCredentials;
  final int tiebreaker;
  final bool nominate;
  final Uint8List? transactionId;
}
