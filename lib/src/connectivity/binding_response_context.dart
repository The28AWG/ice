import 'dart:typed_data';

import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/role_conflict.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/transport_address.dart';

/// Component с завершённой nomination (§8.1.2).
final class NominatedComponentInfo {
  const NominatedComponentInfo({
    required this.streamId,
    required this.componentId,
    required this.validPair,
  });

  final String streamId;
  final int componentId;
  final CandidatePair validPair;
}

/// Результат обработки connectivity check response (§7.2.5).
final class BindingResponseOutcome {
  const BindingResponseOutcome({
    required this.checklistSet,
    required this.validListSet,
    this.newLocalCandidates = const [],
    this.roleConflict,
    this.triggeredPair,
    this.triggeredStreamId,
    this.nominatedComponent,
  });

  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final List<Candidate> newLocalCandidates;
  final RoleConflictOutcome? roleConflict;
  final CandidatePair? triggeredPair;
  final String? triggeredStreamId;
  final NominatedComponentInfo? nominatedComponent;
}

/// Контекст обработки Binding response (§7.2.5).
final class BindingResponseContext {
  const BindingResponseContext({
    required this.pending,
    required this.checklistSet,
    required this.validListSet,
    required this.localCandidates,
    required this.localRole,
    required this.responsePacket,
    required this.responseSource,
    required this.responseDestination,
    this.remotePassword,
  });

  final PendingConnectivityCheck pending;
  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final List<Candidate> localCandidates;
  final IceRole localRole;
  final Uint8List responsePacket;
  final TransportAddress responseSource;
  final TransportAddress responseDestination;
  final String? remotePassword;
}

/// Контекст failure/timeout/ICMP на check (§7.2.5.2).
final class BindingCheckFailureContext {
  const BindingCheckFailureContext({
    required this.pending,
    required this.checklistSet,
    required this.validListSet,
    required this.nominationFailure,
  });

  final PendingConnectivityCheck pending;
  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final bool nominationFailure;
}

/// Контекст успешного Binding response (§7.2.5.3).
final class BindingSuccessContext {
  const BindingSuccessContext({
    required this.pending,
    required this.checklistSet,
    required this.validListSet,
    required this.localCandidates,
    required this.localRole,
    required this.mappedAddress,
  });

  final PendingConnectivityCheck pending;
  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final List<Candidate> localCandidates;
  final IceRole localRole;
  final TransportAddress mappedAddress;
}
