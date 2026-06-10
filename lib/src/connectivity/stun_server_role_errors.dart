import 'package:ice/src/connectivity/stun_binding_response.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/connectivity/stun_server_request_validate.dart';
import 'package:ice/src/connectivity/stun_server_role_resolution.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/types/ice_role.dart';

ServerRoleResolution serverRoleConflictResolution({
  required IncomingBindingContext context,
  required ParsedBindingRequest parsed,
  required StunServerState state,
}) =>
    ServerRoleResolution(
      role: context.localRole,
      tiebreaker: context.tiebreaker,
      errorOutcome: roleConflictErrorOutcome(
        context: context,
        parsed: parsed,
        state: state,
      ),
    );

ServerRoleResolution serverNominationRejectedResolution({
  required IncomingBindingContext context,
  required ParsedBindingRequest parsed,
  required StunServerState state,
  required ({IceRole role, int tiebreaker}) applied,
}) =>
    ServerRoleResolution(
      role: applied.role,
      tiebreaker: applied.tiebreaker,
      errorOutcome: rejectNominationErrorOutcome(
        context: context,
        parsed: parsed,
        state: state,
      ),
    );

StunServerBindingOutcome roleConflictErrorOutcome({
  required IncomingBindingContext context,
  required ParsedBindingRequest parsed,
  required StunServerState state,
}) =>
    StunServerBindingOutcome(
      responsePacket: buildBindingErrorResponse(
        BindingErrorResponse(
          transactionId: parsed.transactionId,
          errorCode: StunErrorCode.roleConflict,
          password: responseSigningPassword(context),
        ),
      ),
      state: state,
    );

StunServerBindingOutcome rejectNominationErrorOutcome({
  required IncomingBindingContext context,
  required ParsedBindingRequest parsed,
  required StunServerState state,
}) =>
    StunServerBindingOutcome(
      responsePacket: buildBindingErrorResponse(
        BindingErrorResponse(
          transactionId: parsed.transactionId,
          errorCode: 400,
          password: responseSigningPassword(context),
        ),
      ),
      state: state,
      rejectNomination: true,
    );
