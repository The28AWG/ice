import 'package:ice/src/connectivity/role_conflict.dart';
import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/connectivity/stun_server_request_validate.dart';
import 'package:ice/src/connectivity/stun_server_role_apply.dart';
import 'package:ice/src/connectivity/stun_server_role_resolution.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';

/// Parsed incoming Binding до lite/full ветвления (§7.3).
final class IncomingBindingPrepared {
  const IncomingBindingPrepared({
    required this.parsed,
    required this.addresses,
    required this.role,
  });

  final ParsedBindingRequest parsed;
  final ServerBindingAddresses addresses;
  final ServerRoleResolution role;
}

/// Парсинг, адреса и role conflict (§7.3).
({IncomingBindingPrepared? ready, StunServerBindingOutcome? error})
prepareIncomingServerBinding({
  required IncomingBindingContext context,
  required StunServerState state,
}) {
  final parsed = parseAndValidateIncomingBinding(context);
  if (parsed == null) {
    return (ready: null, error: null);
  }

  final role = _resolveServerBindingRole(
    context: context,
    parsed: parsed,
    state: state,
  );
  if (role.errorOutcome != null) {
    return (ready: null, error: role.errorOutcome);
  }

  return (
    ready: IncomingBindingPrepared(
      parsed: parsed,
      addresses: resolveServerBindingAddresses(context),
      role: role,
    ),
    error: null,
  );
}

ServerRoleResolution _resolveServerBindingRole({
  required IncomingBindingContext context,
  required ParsedBindingRequest parsed,
  required StunServerState state,
}) =>
    resolveBindingRoleAfterConflict(
      context: context,
      parsed: parsed,
      state: state,
      conflict: detectServerRoleConflict(
        localRole: context.localRole,
        localTiebreaker: context.tiebreaker,
        requestRole: parsed.requestRole,
        requestTiebreaker: parsed.tiebreaker,
      ),
    );
