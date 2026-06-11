import 'package:ice/src/gathering/lite_gatherer.dart';

/// Абстракция discovery host-адресов для lite (§5.2).
///
/// Реальный bind/interface discovery — вне пакета; usage layer
/// передаёт адреса через этот delegate.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Spec: `docs/spec/sections/5_2_lite_gathering.md`.
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
// ignore: one_member_abstracts — injectable delegate для usage layer
abstract interface class LiteHostDiscovery {
  /// Возвращает host-адреса для lite gathering (§5.2).
  Future<List<String>> discoverHosts();
}

/// Собирает lite candidates с адресами из delegate (§5.2).
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
Future<LiteGatherResult> gatherLiteCandidatesWithDiscovery({
  required LiteHostDiscovery discovery,
  required LiteGatherInput input,
}) async {
  final hosts = await discovery.discoverHosts();
  return gatherLiteCandidates(
    LiteGatherInput(
      hosts: hosts,
      componentIds: input.componentIds,
      port: input.port,
      rtcpMuxed: input.rtcpMuxed,
      ipStack: input.ipStack,
      preferIpv4Default: input.preferIpv4Default,
      protocol: input.protocol,
      hostFilter: input.hostFilter,
    ),
  );
}
