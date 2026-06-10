import 'package:ice/src/connectivity/role_conflict.dart';
import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/connectivity/stun_server_role_errors.dart';
import 'package:ice/src/connectivity/stun_server_role_resolution.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/types/ice_role.dart';

/// Роль агента после server role conflict без error response (§7.3.1.1).
({IceRole role, int tiebreaker, bool changed}) applyServerRoleConflict({
  required IceRole localRole,
  required int localTiebreaker,
  required ServerRoleConflictResult conflict,
}) {
  if (conflict.newRole == null) {
    return (role: localRole, tiebreaker: localTiebreaker, changed: false);
  }
  return (
    role: conflict.newRole!,
    tiebreaker: conflict.newTiebreaker ?? localTiebreaker,
    changed: true,
  );
}

/// Role после detectServerRoleConflict (§7.3.1.1, §7.3.1.5).
ServerRoleResolution resolveBindingRoleAfterConflict({
  required IncomingBindingContext context,
  required ParsedBindingRequest parsed,
  required StunServerState state,
  required ServerRoleConflictResult conflict,
}) {
  if (conflict.sendError487) {
    return serverRoleConflictResolution(
      context: context,
      parsed: parsed,
      state: state,
    );
  }

  final applied = applyServerRoleConflict(
    localRole: context.localRole,
    localTiebreaker: context.tiebreaker,
    conflict: conflict,
  );
  if (parsed.useCandidate &&
      applied.role == IceRole.controlled &&
      !context.acceptNomination) {
    return serverNominationRejectedResolution(
      context: context,
      parsed: parsed,
      state: state,
      applied: (role: applied.role, tiebreaker: applied.tiebreaker),
    );
  }

  return ServerRoleResolution(
    role: applied.role,
    tiebreaker: applied.tiebreaker,
    roleChanged: applied.changed,
  );
}
