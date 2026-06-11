import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/transport_address.dart';

/// Режим передачи данных через TURN (§7.2.1, §12.1).
///
/// RFC 8445
/// [§7.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.1),
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
enum TurnDataTransportMode {
  /// CreatePermission во время ICE checks.
  permissionOnly,

  /// ChannelBind RECOMMENDED после завершения ICE.
  channel,
}

/// План TURN transport для relayed selected pair (§12.1 R4).
///
/// RFC 8445
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
final class TurnDataTransportPlan {
  const TurnDataTransportPlan({
    required this.relayBase,
    required this.peerAddress,
    required this.mode,
  });

  final TransportAddress relayBase;
  final TransportAddress peerAddress;
  final TurnDataTransportMode mode;
}

/// RECOMMENDED: отложить ChannelBind до ICE complete (§7.2.1).
///
/// RFC 8445
/// [§7.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.1).
///
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
bool shouldDeferTurnChannelBind({required ChecklistState checklistState}) =>
    checklistState != ChecklistState.completed;

/// Выбирает permission vs channel для relayed пары (§7.2.1, §12).
///
/// RFC 8445
/// [§7.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.1),
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
TurnDataTransportPlan? planTurnDataTransport({
  required CandidatePair pair,
  required ChecklistState checklistState,
}) {
  if (pair.local.type != CandidateType.relayed) {
    return null;
  }
  final mode = shouldDeferTurnChannelBind(checklistState: checklistState)
      ? TurnDataTransportMode.permissionOnly
      : TurnDataTransportMode.channel;
  return TurnDataTransportPlan(
    relayBase: pair.local.base,
    peerAddress: pair.remote.address,
    mode: mode,
  );
}
