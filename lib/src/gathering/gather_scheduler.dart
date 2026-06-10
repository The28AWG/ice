import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/transport_address.dart';

/// Цель STUN/TURN транзакции при gathering (§5.1.1.2).
sealed class GatherServerTarget {
  const GatherServerTarget(this.address);

  final TransportAddress address;
}

/// STUN server target (§5.1.1.2).
final class StunServerTarget extends GatherServerTarget {
  const StunServerTarget(super.address);
}

/// TURN server target (§5.1.1.2).
final class TurnServerTarget extends GatherServerTarget {
  const TurnServerTarget(super.address);
}

/// Элемент очереди gathering (§5.1.1.2).
final class GatherWorkItem {
  const GatherWorkItem({
    required this.hostCandidate,
    required this.server,
  });

  final Candidate hostCandidate;
  final GatherServerTarget server;
}

/// План host × STUN/TURN транзакций (§5.1.1.2).
final class GatherWorkPlan {
  const GatherWorkPlan({
    required this.hostCandidates,
    required this.stunServers,
    required this.turnServers,
    required this.gatherStun,
    required this.gatherTurn,
  });

  final List<Candidate> hostCandidates;
  final List<TransportAddress> stunServers;
  final List<TransportAddress> turnServers;
  final bool gatherStun;
  final bool gatherTurn;
}

/// Планирует host × STUN/TURN пары (§5.1.1.2).
List<GatherWorkItem> planGatherWork(GatherWorkPlan plan) {
  final work = <GatherWorkItem>[];
  for (final host in plan.hostCandidates) {
    if (plan.gatherStun) {
      for (final server in plan.stunServers) {
        work.add(GatherWorkItem(
          hostCandidate: host,
          server: StunServerTarget(server),
        ));
      }
    }
    if (plan.gatherTurn) {
      for (final server in plan.turnServers) {
        work.add(GatherWorkItem(
          hostCandidate: host,
          server: TurnServerTarget(server),
        ));
      }
    }
  }
  return work;
}

/// Callback между транзакциями для Ta pacing (§5.1.1.2 R11).
typedef TaDelay = Future<void> Function(Duration ta);

/// Выполняет work не чаще одной транзакции на Ta (§5.1.1.2).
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
