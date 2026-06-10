import 'package:ice/src/gathering/lite_gatherer.dart';

/// Абстракция discovery host-адресов для lite (§5.2).
///
/// Реальный bind/interface discovery — вне пакета; usage layer
/// передаёт адреса через этот delegate.
// ignore: one_member_abstracts — injectable delegate для usage layer
abstract interface class LiteHostDiscovery {
  Future<List<String>> discoverHosts();
}

/// Собирает lite candidates с адресами из delegate (§5.2).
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
