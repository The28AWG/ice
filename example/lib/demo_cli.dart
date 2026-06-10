import 'dart:io';

import 'package:ice_example/create_peer_transport.dart';
import 'package:ice_example/demo_logger.dart';
import 'package:ice_example/demo_peer_launch.dart';
import 'package:ice_example/ice_peer.dart';
import 'package:ice_example/local_hosts.dart';
import 'package:ice_example/peer_bind_config.dart';
import 'package:ice_example/peer_transport.dart';
import 'package:ice_example/signaling_client.dart';
import 'package:ice_example/signaling_server.dart';

/// Роль CLI-демо.
enum DemoRole {
  signal,
  caller,
  answerer,
  unknown,
}

/// Параметры запуска из argv.
final class DemoCliConfig {
  const DemoCliConfig({
    required this.role,
    required this.host,
    required this.port,
    required this.signalUrl,
    required this.transportMode,
    required this.bind,
    this.icePort,
  });

  final DemoRole role;
  final String host;
  final int port;
  final String signalUrl;
  final PeerTransportMode transportMode;
  final PeerBindConfig bind;

  /// Фиксированный ICE listen-порт peer'ов; `null` — ephemeral.
  final int? icePort;
}

DemoCliConfig parseDemoCliConfig(List<String> args) {
  final role = parseDemoRole(args.isNotEmpty ? args.first : '');
  final host = cliOption(args, '--host') ?? '0.0.0.0';
  final port = int.tryParse(cliOption(args, '--port') ?? '') ?? 8765;
  final signalUrl = _resolveSignalUrl(
    host: host,
    port: port,
    args: args,
    role: role,
  );
  return DemoCliConfig(
    role: role,
    host: host,
    port: port,
    signalUrl: signalUrl,
    transportMode: PeerTransportMode.parse(cliOption(args, '--transport')),
    bind: PeerBindConfig.parse(cliOption(args, '--bind')),
    icePort: parseIcePort(args),
  );
}

int? parseIcePort(List<String> args) {
  final raw = cliOption(args, '--ice-port');
  if (raw == null) {
    return null;
  }
  final port = int.tryParse(raw);
  if (port == null || port < 1 || port > 65535) {
    throw ArgumentError.value(raw, '--ice-port', 'must be 1..65535');
  }
  return port;
}

String _resolveSignalUrl({
  required String host,
  required int port,
  required List<String> args,
  required DemoRole role,
}) {
  final explicit = cliOption(args, '--signal');
  if (explicit != null) {
    return explicit;
  }
  if (role == DemoRole.signal) {
    return 'ws://127.0.0.1:$port';
  }
  if (host == '0.0.0.0' || host == '::') {
    throw ArgumentError(
      'Signaling URL required: pass --signal ws://<reachable-ip>:$port '
      'when --host is $host',
    );
  }
  return 'ws://$host:$port';
}

DemoRole parseDemoRole(String raw) => switch (raw) {
      'signal' || 'signaling' => DemoRole.signal,
      'caller' || 'offerer' => DemoRole.caller,
      'answerer' || 'answer' || 'waiter' => DemoRole.answerer,
      _ => DemoRole.unknown,
    };

Future<void> runDemoCli(DemoCliConfig config) async {
  switch (config.role) {
    case DemoRole.signal:
      await runSignalingServer(
        logger: const ConsoleDemoLogger('signal'),
        host: config.host,
        port: config.port,
      );
    case DemoRole.caller:
      await runDemoPeer(
        DemoPeerLaunch(
          role: 'caller',
          isInitiator: true,
          signalUrl: config.signalUrl,
          transportMode: config.transportMode,
          bind: config.bind,
          icePort: config.icePort,
        ),
      );
    case DemoRole.answerer:
      await runDemoPeer(
        DemoPeerLaunch(
          role: 'answerer',
          isInitiator: false,
          signalUrl: config.signalUrl,
          transportMode: config.transportMode,
          bind: config.bind,
          icePort: config.icePort,
        ),
      );
    case DemoRole.unknown:
      printDemoUsage();
      exitCode = 64;
  }
}

Future<void> runDemoPeer(DemoPeerLaunch launch) async {
  final logger = ConsoleDemoLogger(launch.role);
  final hosts = await resolveBindHosts(launch.bind);
  logger.info('Bind hosts: ${hosts.join(', ')}');
  final transport = await createPeerTransport(
    mode: launch.transportMode,
    bind: launch.bind,
    icePort: launch.icePort,
  );
  logger.info(
    '${transport.protocol.name.toUpperCase()} listening on '
    '${transport.listenAddress} (${transport.candidates.length} candidates)',
  );

  final signaling = SignalingClient(
    logger: logger,
    role: launch.role,
    url: launch.signalUrl,
  );
  await signaling.connect();

  await IcePeer(
    isInitiator: launch.isInitiator,
    logger: logger,
    signaling: signaling,
    transport: transport,
  ).run();
}

void printDemoUsage() {
  stderr.writeln(
    'Usage: dart run :ice_demo <signal|caller|answerer> '
    '[--bind auto|loopback|<ip>] [--transport udp|tcp] [--ice-port N] '
    '[--host 0.0.0.0] [--port 8765] [--signal ws://host:port]',
  );
}

String? cliOption(List<String> args, String name) {
  final index = args.indexOf(name);
  if (index < 0 || index + 1 >= args.length) {
    return null;
  }
  return args[index + 1];
}
