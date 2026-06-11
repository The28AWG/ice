import 'package:ice/src/types/transport_address.dart';

/// Результат STUN Binding при gathering (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class StunBindingGatherResult {
  const StunBindingGatherResult({required this.mappedAddress});

  final TransportAddress mappedAddress;
}

/// Результат TURN Allocate при gathering (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class TurnAllocateGatherResult {
  const TurnAllocateGatherResult({
    required this.mappedAddress,
    required this.relayedAddress,
  });

  final TransportAddress mappedAddress;
  final TransportAddress relayedAddress;
}

/// Исход TURN Allocate (§5.1.1.2 — fallback на Binding).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
enum TurnAllocateOutcome { success, resourceExhausted, failed }

/// Запрос STUN Binding с host base (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class StunBindingGatherRequest {
  const StunBindingGatherRequest({
    required this.localBase,
    required this.stunServer,
  });

  final TransportAddress localBase;
  final TransportAddress stunServer;
}

/// Запрос TURN Allocate с host base (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class TurnAllocateGatherRequest {
  const TurnAllocateGatherRequest({
    required this.localBase,
    required this.turnServer,
  });

  final TransportAddress localBase;
  final TransportAddress turnServer;
}

/// Абстракция STUN/TURN для gathering — без raw Socket (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
abstract interface class GatherTransport {
  /// STUN Binding для srflx candidate (§5.1.1.2).
  Future<StunBindingGatherResult?> stunBinding(
    StunBindingGatherRequest request,
  );

  /// TURN Allocate для relay candidate (§5.1.1.2).
  Future<({TurnAllocateOutcome outcome, TurnAllocateGatherResult? result})>
  turnAllocate(TurnAllocateGatherRequest request);
}
