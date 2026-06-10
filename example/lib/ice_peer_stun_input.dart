import 'dart:typed_data';

import 'package:ice/ice.dart';

/// Вход обработки входящего Binding request (§7.3).
final class IncomingBindingRequestInput {
  const IncomingBindingRequestInput({
    required this.state,
    required this.checker,
    required this.remoteCredentials,
    required this.packet,
    required this.source,
    required this.receivedOn,
  });

  final IceAgentState state;
  final ConnectivityChecker checker;
  final IceCredentials remoteCredentials;
  final Uint8List packet;
  final TransportAddress source;
  final TransportAddress receivedOn;
}

/// Вход обработки Binding response (§7.2.5).
final class IncomingBindingResponseInput {
  const IncomingBindingResponseInput({
    required this.state,
    required this.rtoTracker,
    required this.remoteCredentials,
    required this.packet,
    required this.source,
    required this.receivedOn,
  });

  final IceAgentState state;
  final ConnectivityRtoTracker rtoTracker;
  final IceCredentials remoteCredentials;
  final Uint8List packet;
  final TransportAddress source;
  final TransportAddress receivedOn;
}
