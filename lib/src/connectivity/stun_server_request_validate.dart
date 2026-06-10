import 'package:ice/src/connectivity/relay_binding_address.dart';
import 'package:ice/src/connectivity/stun_credentials.dart';
import 'package:ice/src/connectivity/stun_message_integrity.dart';
import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/types/transport_address.dart';

/// Адреса peer/mapped для server Binding response (§7.3).
final class ServerBindingAddresses {
  const ServerBindingAddresses({
    required this.peerSource,
    required this.mappedForResponse,
  });

  final TransportAddress peerSource;
  final TransportAddress mappedForResponse;
}

/// Парсит и валидирует входящий Binding request (§7.3).
ParsedBindingRequest? parseAndValidateIncomingBinding(
  IncomingBindingContext context,
) {
  final parsed = parseStunBindingRequest(context.packet);
  if (parsed == null) {
    return null;
  }
  if (!validateServerUsername(
    username: parsed.username,
    localUsernameFragment: context.localCredentials.usernameFragment,
  )) {
    return null;
  }
  if (shouldVerifyBindingRequestAuth(
    peerAnswerReceived: context.peerAnswerReceived,
    remotePassword: context.remoteCredentials?.password,
  )) {
    if (!verifyIncomingBindingRequestAuth(
      packet: context.packet,
      localPassword: context.localCredentials.password,
    )) {
      return null;
    }
  }
  return parsed;
}

/// Peer source и mapped address с учётом relay (§7.3).
ServerBindingAddresses resolveServerBindingAddresses(
  IncomingBindingContext context,
) {
  final peerSource = resolveRelayBindingPeerAddress(
    viaRelay: context.viaRelay,
    sourceAddress: context.sourceAddress,
    relayPeerAddress: context.relayPeerAddress,
    turnPacket: context.turnWrapperPacket,
  );
  final mappedForResponse = resolveRelayBindingMappedAddress(
    viaRelay: context.viaRelay,
    mappedAddress: context.mappedAddress,
    peerSource: peerSource,
  );
  return ServerBindingAddresses(
    peerSource: peerSource,
    mappedForResponse: mappedForResponse,
  );
}

/// Password для MI в ответе: local после answer, иначе пустой (§7.2.2, §7.3).
String responseSigningPassword(IncomingBindingContext context) {
  if (!context.peerAnswerReceived) {
    return '';
  }
  return context.localCredentials.password;
}
