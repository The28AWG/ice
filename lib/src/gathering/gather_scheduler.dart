import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/transport_address.dart';

/// Цель STUN/TURN транзакции при gathering.
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
sealed class GatherServerTarget {
  /// Создаёт server target с transport address.
  const GatherServerTarget(this.address);

  /// STUN или TURN server address.
  final TransportAddress address;
}

/// STUN server target для srflx gathering.
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
final class StunServerTarget extends GatherServerTarget {
  /// Создаёт STUN server target.
  const StunServerTarget(super.address);
}

/// TURN server target для relayed gathering.
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
final class TurnServerTarget extends GatherServerTarget {
  /// Создаёт TURN server target.
  const TurnServerTarget(super.address);
}

/// Элемент очереди gathering (host × server транзакция).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
final class GatherWorkItem {
  /// Создаёт work item для одной gathering транзакции.
  const GatherWorkItem({required this.hostCandidate, required this.server});

  /// Host candidate (local base).
  final Candidate hostCandidate;

  /// STUN или TURN server target.
  final GatherServerTarget server;
}

/// План host × STUN/TURN транзакций для gathering.
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
final class GatherWorkPlan {
  /// Создаёт план gathering work.
  const GatherWorkPlan({
    required this.hostCandidates,
    required this.stunServers,
    required this.turnServers,
    required this.gatherStun,
    required this.gatherTurn,
  });

  /// Host candidates для gathering.
  final List<Candidate> hostCandidates;

  /// Configured STUN servers.
  final List<TransportAddress> stunServers;

  /// Configured TURN servers.
  final List<TransportAddress> turnServers;

  /// Включить srflx gathering.
  final bool gatherStun;

  /// Включить relayed gathering.
  final bool gatherTurn;
}

/// Планирует host × STUN/TURN пары для gathering.
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
List<GatherWorkItem> planGatherWork(GatherWorkPlan plan) {
  final work = <GatherWorkItem>[];
  for (final host in plan.hostCandidates) {
    if (plan.gatherStun) {
      for (final server in plan.stunServers) {
        work.add(
          GatherWorkItem(hostCandidate: host, server: StunServerTarget(server)),
        );
      }
    }
    if (plan.gatherTurn) {
      for (final server in plan.turnServers) {
        work.add(
          GatherWorkItem(hostCandidate: host, server: TurnServerTarget(server)),
        );
      }
    }
  }
  return work;
}

/// Callback между транзакциями для Ta pacing.
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2)
/// (R11), [§14.2](https://datatracker.ietf.org/doc/html/rfc8445#section-14.2).
typedef TaDelay = Future<void> Function(Duration ta);

/// Выполняет gathering work не чаще одной транзакции на Ta.
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2)
/// (R11), [§14.2](https://datatracker.ietf.org/doc/html/rfc8445#section-14.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
Future<void> runGatherWorkPaced({
  required List<GatherWorkItem> work,
  required Duration ta,
  required Future<void> Function(GatherWorkItem item) onItem,
  TaDelay delay = _defaultTaDelay,
}) async {
  for (var i = 0; i < work.length; i++) {
    if (i > 0) {
      await delay(ta);
    }
    await onItem(work[i]);
  }
}

Future<void> _defaultTaDelay(Duration ta) => Future<void>.delayed(ta);
