import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/types/ice_role.dart';

/// Роль агента после server role conflict (§7.3.1.1).
final class ServerRoleResolution {
  const ServerRoleResolution({
    required this.role,
    required this.tiebreaker,
    this.errorOutcome,
    this.roleChanged = false,
  });

  final IceRole role;
  final int tiebreaker;
  final StunServerBindingOutcome? errorOutcome;
  final bool roleChanged;
}
