import 'dart:io';

import 'package:ice_example/demo_logger.dart';
import 'package:ice_example/signaling_room.dart';

/// WebSocket hub: ретранслирует offer/answer между caller и answerer.
Future<void> runSignalingServer({
  required DemoLogger logger,
  String host = '127.0.0.1',
  int port = 8765,
}) async {
  final server = await HttpServer.bind(host, port);
  logger.info('Signaling server ws://$host:$port');
  final room = SignalingRoom(logger);

  await for (final request in server) {
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.badRequest;
      await request.response.close();
      continue;
    }
    room.attach(await WebSocketTransformer.upgrade(request));
  }
}
