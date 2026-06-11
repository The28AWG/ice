import 'dart:convert';
import 'dart:io';

import 'package:ice_example/demo_logger.dart';

/// Состояние signaling hub: caller + answerer.
final class SignalingRoom {
  SignalingRoom();

  static const DemoLogger logger = ConsoleDemoLogger('signal');
  WebSocket? caller;
  WebSocket? answerer;

  void attach(WebSocket socket) {
    socket.listen(
      (message) => _onMessage(socket, message),
      onDone: () => _onDisconnect(socket),
    );
  }

  void _onMessage(WebSocket socket, Object? message) {
    if (message is! String) {
      return;
    }
    final decoded = jsonDecode(message);
    if (decoded is! Map<String, Object?>) {
      return;
    }
    if (_handleRegister(socket, decoded)) {
      return;
    }
    _relay(socket, message, decoded['type']);
  }

  bool _handleRegister(WebSocket socket, Map<String, Object?> decoded) {
    if (decoded['type'] != 'register') {
      return false;
    }
    final role = decoded['role'];
    if (role == 'caller') {
      caller = socket;
      logger.info('Caller registered');
    } else if (role == 'answerer') {
      answerer = socket;
      logger.info('Answerer registered');
    }
    _notifyPeerReady();
    return true;
  }

  void _relay(WebSocket socket, String message, Object? type) {
    if (identical(socket, caller)) {
      answerer?.add(message);
      logger.info('Relay caller→answerer: $type');
      return;
    }
    if (identical(socket, answerer)) {
      caller?.add(message);
      logger.info('Relay answerer→caller: $type');
    }
  }

  void _notifyPeerReady() {
    if (caller == null || answerer == null) {
      return;
    }
    final ready = jsonEncode({'type': 'peer_ready'});
    caller!.add(ready);
    answerer!.add(ready);
    logger.info('Both peers connected');
  }

  void _onDisconnect(WebSocket socket) {
    if (identical(socket, caller)) {
      caller = null;
    }
    if (identical(socket, answerer)) {
      answerer = null;
    }
    logger.info('Peer disconnected');
  }
}
