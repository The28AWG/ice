import 'package:ice/src/types/transport_address.dart';

/// Результат STUN Binding при gathering (§5.1.1.2).
final class StunBindingGatherResult {
  const StunBindingGatherResult({required this.mappedAddress});

  final TransportAddress mappedAddress;
}

/// Результат TURN Allocate при gathering (§5.1.1.2).
final class TurnAllocateGatherResult {
  const TurnAllocateGatherResult({
    required this.mappedAddress,
    required this.relayedAddress,
  });

  final TransportAddress mappedAddress;
  final TransportAddress relayedAddress;
}

/// Исход TURN Allocate (§5.1.1.2 — fallback на Binding).
enum TurnAllocateOutcome {
  success,
  resourceExhausted,
  failed,
}

/// Запрос STUN Binding с host base (§5.1.1.2).
final class StunBindingGatherRequest {
  const StunBindingGatherRequest({
    required this.localBase,
    required this.stunServer,
  });

  final TransportAddress localBase;
  final TransportAddress stunServer;
}

/// Запрос TURN Allocate с host base (§5.1.1.2).
final class TurnAllocateGatherRequest {
  const TurnAllocateGatherRequest({
    required this.localBase,
    required this.turnServer,
  });

  final TransportAddress localBase;
  final TransportAddress turnServer;
}

/// Абстракция STUN/TURN для gathering — без raw Socket (§5.1.1.2).
abstract interface class GatherTransport {
  Future<StunBindingGatherResult?> stunBinding(StunBindingGatherRequest request);

  Future<({TurnAllocateOutcome outcome, TurnAllocateGatherResult? result})>
      turnAllocate(TurnAllocateGatherRequest request);
}
