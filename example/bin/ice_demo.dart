import 'package:ice_example/demo_cli.dart';

/// Демо ICE: signaling + прямой UDP/TCP между caller и answerer.
///
/// UDP (по умолчанию):
///   dart run :ice_demo signal
///   dart run :ice_demo answerer
///   dart run :ice_demo caller
///
/// TCP:
///   dart run :ice_demo signal --port 8766
///   dart run :ice_demo answerer --transport tcp --signal ws://127.0.0.1:8766
///   dart run :ice_demo caller --transport tcp --signal ws://127.0.0.1:8766
Future<void> main(List<String> args) => runDemoCli(parseDemoCliConfig(args));
