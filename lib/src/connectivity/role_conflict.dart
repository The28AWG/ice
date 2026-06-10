import 'package:ice/src/agent/tiebreaker.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/pair_state.dart';

/// Результат обработки 487 Role Conflict (§7.2.5.1).
final class RoleConflictOutcome {
  const RoleConflictOutcome({
    required this.newRole,
    required this.newTiebreaker,
    required this.checklistSet,
    required this.triggeredPair,
    required this.streamId,
  });

  final IceRole newRole;
  final int newTiebreaker;
  final ChecklistSet checklistSet;
  final CandidatePair triggeredPair;
  final String streamId;
}

/// Результат server-side role conflict (§7.3.1.1).
final class ServerRoleConflictResult {
  const ServerRoleConflictResult({
    required this.sendError487,
    this.newRole,
    this.newTiebreaker,
  });

  final bool sendError487;
  final IceRole? newRole;
  final int? newTiebreaker;
}

/// Детектирует role conflict на сервере (§7.3.1.1).
ServerRoleConflictResult detectServerRoleConflict({
  required IceRole localRole,
  required int localTiebreaker,
  required IceRole? requestRole,
  required int? requestTiebreaker,
}) {
  if (requestRole == null || requestTiebreaker == null) {
    return const ServerRoleConflictResult(sendError487: false);
  }

  if (localRole == IceRole.controlling &&
      requestRole == IceRole.controlling) {
    if (compareIceTiebreakers(localTiebreaker, requestTiebreaker) >= 0) {
      return const ServerRoleConflictResult(sendError487: true);
    }
    return ServerRoleConflictResult(
      sendError487: false,
      newRole: IceRole.controlled,
      newTiebreaker: generateTiebreaker(),
    );
  }

  if (localRole == IceRole.controlled && requestRole == IceRole.controlled) {
    if (compareIceTiebreakers(localTiebreaker, requestTiebreaker) >= 0) {
      return ServerRoleConflictResult(
        sendError487: false,
        newRole: IceRole.controlling,
        newTiebreaker: generateTiebreaker(),
      );
    }
    return const ServerRoleConflictResult(sendError487: true);
  }

  return const ServerRoleConflictResult(sendError487: false);
}

/// Переключает роль после 487 (§7.2.5.1).
IceRole switchRoleAfterConflict(IceRole previous) => switch (previous) {
      IceRole.controlling => IceRole.controlled,
      IceRole.controlled => IceRole.controlling,
    };

/// Обрабатывает 487: смена роли, Waiting + triggered queue (§7.2.5.1).
RoleConflictOutcome handleRoleConflictResponse({
  required PendingConnectivityCheck pending,
  required ChecklistSet checklistSet,
  required IceRole localRole,
}) {
  final newRole = switchRoleAfterConflict(localRole);
  final newTiebreaker = generateTiebreaker();

  var updated = _setPairWaiting(
    set: checklistSet,
    streamId: pending.streamId,
    target: pending.pair,
  );
  updated = resortChecklistSetForRole(set: updated, localRole: newRole);

  return RoleConflictOutcome(
    newRole: newRole,
    newTiebreaker: newTiebreaker,
    checklistSet: updated,
    triggeredPair: pending.pair.copyWith(state: PairState.waiting),
    streamId: pending.streamId,
  );
}

ChecklistSet _setPairWaiting({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) {
  final checklists = set.checklists.map((checklist) {
    if (checklist.streamId != streamId) {
      return checklist;
    }
    final pairs = checklist.pairs.map((pair) {
      if (pair.local == target.local && pair.remote == target.remote) {
        return pair.copyWith(state: PairState.waiting);
      }
      return pair;
    }).toList();
    return checklist.copyWith(pairs: pairs);
  }).toList();
  return ChecklistSet(checklists: checklists);
}
