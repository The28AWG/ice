import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';

/// Контекст redetermination роли при restart (§6.1.1, §9).
///
/// RFC 8445
/// [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1),
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Tests: `test/spec/rfc_9_restart_test.dart`.
final class RoleRedeterminationContext {
  const RoleRedeterminationContext({
    required this.previousLocal,
    required this.newLocal,
    required this.peerImplementation,
    required this.previousRole,
    required this.roleConflictOccurred,
  });

  final IceImplementation previousLocal;
  final IceImplementation newLocal;
  final IceImplementation peerImplementation;
  final IceRole previousRole;
  final bool roleConflictOccurred;
}

/// Вход resolve роли при ICE restart (§6.1.1, §9).
///
/// RFC 8445
/// [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1),
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
///
/// Tests: `test/spec/rfc_9_restart_test.dart`.
final class RoleRestartInput {
  const RoleRestartInput({
    required this.previousRole,
    required this.previousLocal,
    required this.newLocal,
    required this.peerImplementation,
    required this.isInitiator,
    required this.roleConflictOccurred,
    required this.peerRequestedRedetermination,
  });

  final IceRole previousRole;
  final IceImplementation previousLocal;
  final IceImplementation newLocal;
  final IceImplementation peerImplementation;
  final bool isInitiator;
  final bool roleConflictOccurred;
  final bool peerRequestedRedetermination;
}
