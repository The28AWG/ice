import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ice/ice.dart';
import 'package:ice_example/demo_logger.dart';
import 'package:ice_example/ice_signaling_codec.dart';

/// Клиент signaling: регистрация роли и обмен ICE-параметрами.
final class SignalingClient {
  SignalingClient({
    required this.logger,
    required this.role,
    required this.url,
  });

  final DemoLogger logger;
  final String role;
  final String url;

  WebSocket? _socket;
  final _messages = StreamController<Map<String, Object?>>.broadcast();

  Stream<Map<String, Object?>> get messages => _messages.stream;

  Future<void> connect() async {
    _socket = await WebSocket.connect(url);
    _socket!.listen(
      (message) {
        if (message is! String) {
          return;
        }
        final decoded = jsonDecode(message);
        if (decoded is Map<String, Object?>) {
          _messages.add(decoded);
        }
      },
      onError: (Object error) => logger.error('WebSocket error: $error'),
    );
    await send({'type': 'register', 'role': role});
    logger.info('Connected to $url as $role');
  }

  Future<void> send(Map<String, Object?> message) {
    _socket?.add(jsonEncode(message));
    return Future<void>.value();
  }

  Future<void> sendOffer(IceParameters params) => send({
        'type': 'offer',
        'parameters': encodeIceParameters(params),
      });

  Future<void> sendAnswer(IceParameters params) => send({
        'type': 'answer',
        'parameters': encodeIceParameters(params),
      });

  Future<Map<String, Object?>> waitFor(String type) async {
    await for (final message in messages) {
      if (message['type'] == type) {
        return message;
      }
    }
    throw StateError('Signaling stream closed before $type');
  }

  Future<void> close() async {
    await _socket?.close();
    await _messages.close();
  }
}
