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
  final _inbox = <Map<String, Object?>>[];
  var _inboxNotify = Completer<void>();

  Future<void> connect() async {
    _socket = await WebSocket.connect(url);
    _socket!.listen(
      (message) {
        if (message is! String) {
          return;
        }
        final decoded = jsonDecode(message);
        if (decoded is Map<String, Object?>) {
          _enqueue(decoded);
        }
      },
      onError: (Object error) => logger.error('WebSocket error: $error'),
      onDone: () {
        if (!_inboxNotify.isCompleted) {
          _inboxNotify.complete();
        }
      },
    );
    await send({'type': 'register', 'role': role});
    logger.info('Connected to $url as $role');
  }

  void _enqueue(Map<String, Object?> message) {
    _inbox.add(message);
    if (!_inboxNotify.isCompleted) {
      _inboxNotify.complete();
    }
    _inboxNotify = Completer<void>();
  }

  Future<void> send(Map<String, Object?> message) {
    _socket?.add(jsonEncode(message));
    return Future<void>.value();
  }

  Future<void> sendOffer(IceParameters params) =>
      send({'type': 'offer', 'parameters': encodeIceParameters(params)});

  Future<void> sendAnswer(IceParameters params) =>
      send({'type': 'answer', 'parameters': encodeIceParameters(params)});

  Future<Map<String, Object?>> waitFor(String type) async {
    while (true) {
      for (var i = 0; i < _inbox.length; i++) {
        final message = _inbox[i];
        if (message['type'] == type) {
          _inbox.removeAt(i);
          return message;
        }
      }
      await _inboxNotify.future;
    }
  }

  Future<void> close() async {
    await _socket?.close();
    if (!_inboxNotify.isCompleted) {
      _inboxNotify.complete();
    }
  }
}
