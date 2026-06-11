import 'package:ice/src/agent/role_restart_input.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';

export 'package:ice/src/agent/role_restart_input.dart';

/// Начальная роль агента (§6.1.1).
///
/// RFC 8445
/// [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1).
///
/// Spec: `docs/spec/sections/6_1_1_role.md`.
/// Tests: `test/spec/rfc_6_1_1_role_test.dart`.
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
///
/// RFC 8445
/// [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1),
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Tests: `test/spec/rfc_6_1_1_role_test.dart`, `test/spec/rfc_9_restart_test.dart`.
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
///
/// RFC 8445
/// [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1),
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Tests: `test/spec/rfc_9_restart_test.dart`.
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
