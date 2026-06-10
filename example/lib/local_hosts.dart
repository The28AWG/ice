import 'dart:io';

import 'package:ice/ice.dart';
import 'package:ice_example/peer_bind_config.dart';

/// Собирает gatherable IPv4-адреса локальных интерфейсов (§5.1.1.1).
Future<List<String>> discoverGatherableIpv4Hosts() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLinkLocal: false,
  );
  final raw = <String>[];
  for (final iface in interfaces) {
    for (final addr in iface.addresses) {
      raw.add(addr.address);
    }
  }
  return filterGatherableHosts(raw);
}

/// Разрешает список host-адресов для bind по режиму CLI.
Future<List<String>> resolveBindHosts(PeerBindConfig bind) async {
  switch (bind.mode) {
    case PeerBindMode.loopback:
      return const ['127.0.0.1'];
    case PeerBindMode.specific:
      return [bind.address!];
    case PeerBindMode.auto:
      final hosts = await discoverGatherableIpv4Hosts();
      if (hosts.isEmpty) {
        throw StateError(
          'No gatherable IPv4 interfaces found; use --bind loopback or --bind <ip>',
        );
      }
      return hosts;
  }
}
