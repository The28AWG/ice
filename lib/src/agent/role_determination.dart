import 'package:ice/src/agent/role_restart_input.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';

export 'package:ice/src/agent/role_restart_input.dart';

/// Начальная роль агента (§6.1.1).
IceRole determineInitialRole({
  required IceImplementation localImplementation,
  required IceImplementation peerImplementation,
  required bool isInitiator,
}) {
  if (localImplementation == IceImplementation.full &&
      peerImplementation == IceImplementation.lite) {
    return IceRole.controlling;
  }
  if (localImplementation == IceImplementation.lite &&
      peerImplementation == IceImplementation.full) {
    return IceRole.controlled;
  }
  return isInitiator ? IceRole.controlling : IceRole.controlled;
}

/// Нужно ли пересчитать роль при ICE restart (§6.1.1, §9).
bool mayRedetermineRoleOnRestart(RoleRedeterminationContext context) {
  if (context.roleConflictOccurred) {
    return true;
  }
  if (context.previousLocal != context.newLocal) {
    return true;
  }
  if (context.previousLocal == IceImplementation.full &&
      context.newLocal == IceImplementation.lite &&
      context.previousRole == IceRole.controlling &&
      context.peerImplementation == IceImplementation.full) {
    return true;
  }
  return false;
}

/// Роль после restart: сохранить или пересчитать (§6.1.1, §9).
IceRole resolveRoleOnRestart(RoleRestartInput input) {
  if (input.peerRequestedRedetermination ||
      mayRedetermineRoleOnRestart(
        RoleRedeterminationContext(
          previousLocal: input.previousLocal,
          newLocal: input.newLocal,
          peerImplementation: input.peerImplementation,
          previousRole: input.previousRole,
          roleConflictOccurred: input.roleConflictOccurred,
        ),
      )) {
    return determineInitialRole(
      localImplementation: input.newLocal,
      peerImplementation: input.peerImplementation,
      isInitiator: input.isInitiator,
    );
  }
  return input.previousRole;
}
