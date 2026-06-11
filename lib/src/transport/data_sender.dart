import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/transport/selected_pair_resolver.dart';
import 'package:ice/src/transport/turn_data_transport.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/transport_address.dart';

/// Путь отправки данных: base local → remote (§12.1).
///
/// RFC 8445
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
final class DataSendPath {
  const DataSendPath({
    required this.pair,
    required this.source,
    required this.destination,
    this.turnTransportMode,
  });

  final CandidatePair pair;
  final TransportAddress source;
  final TransportAddress destination;
  final TurnDataTransportMode? turnTransportMode;

  /// Отправка через TURN relay (local candidate type relayed) (§12.1).
  bool get viaRelay => pair.local.type == CandidateType.relayed;
}

/// Контекст отправки для одного component (§12).
///
/// RFC 8445
/// [§12](https://datatracker.ietf.org/doc/html/rfc8445#section-12).
///
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
final class DataSendContext {
  const DataSendContext({
    required this.componentId,
    required this.validList,
    required this.checklistState,
    required this.implementation,
    required this.localRole,
    required this.iceOptions,
    required this.streamComponentIds,
    this.previousSelected,
  });

  final int componentId;
  final ValidList validList;
  final ChecklistState checklistState;
  final IceImplementation implementation;
  final IceRole localRole;
  final Set<String> iceOptions;
  final Set<int> streamComponentIds;
  final CandidatePair? previousSelected;
}

/// Можно ли отправлять данные для stream (§12.1, §12.1.1).
///
/// RFC 8445
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
bool canSendForStream(DataSendContext context) {
  if (context.implementation == IceImplementation.lite) {
    for (final componentId in context.streamComponentIds) {
      if (!context.validList.hasValidPairForComponent(componentId)) {
        return false;
      }
    }
    return context.streamComponentIds.isNotEmpty;
  }

  if (!hasSelectedPairsForAllComponents(_streamQuery(context))) {
    return context.validList.hasValidPairForComponent(context.componentId);
  }
  return true;
}

/// Разрешает пару и адреса для отправки (§12.1).
///
/// RFC 8445
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
DataSendPath? resolveSendPath(DataSendContext context) {
  if (!canSendForStream(context)) {
    return null;
  }

  final pair = _resolveSendPair(context);
  if (pair == null) {
    return null;
  }

  final turnPlan = planTurnDataTransport(
    pair: pair,
    checklistState: context.checklistState,
  );

  return DataSendPath(
    pair: pair,
    source: pair.local.base,
    destination: pair.remote.address,
    turnTransportMode: turnPlan?.mode,
  );
}

CandidatePair? _resolveSendPair(DataSendContext context) {
  if (hasSelectedPairsForAllComponents(_streamQuery(context))) {
    return resolveSelectedPairForComponent(
      SelectedPairQuery(
        validList: context.validList,
        componentId: context.componentId,
        checklistState: context.checklistState,
        localRole: context.localRole,
        iceOptions: context.iceOptions,
        previousSelectedFromRestart: context.previousSelected,
      ),
    );
  }
  return _pickValidPairForSend(context);
}

CandidatePair? _pickValidPairForSend(DataSendContext context) {
  CandidatePair? best;
  var bestPriority = -1;
  for (final pair in context.validList.pairs) {
    if (pair.local.componentId != context.componentId) {
      continue;
    }
    final priority = computePairPriorityForRole(
      local: pair.local,
      remote: pair.remote,
      localRole: context.localRole,
    );
    if (priority > bestPriority) {
      bestPriority = priority;
      best = pair;
    }
  }
  return best;
}

StreamSelectedPairQuery _streamQuery(DataSendContext context) =>
    StreamSelectedPairQuery(
      validList: context.validList,
      componentIds: context.streamComponentIds,
      checklistState: context.checklistState,
      localRole: context.localRole,
      iceOptions: context.iceOptions,
    );
