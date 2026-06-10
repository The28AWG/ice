import 'package:ice_example/local_hosts.dart';
import 'package:ice_example/peer_bind_config.dart';
import 'package:ice_example/peer_transport.dart';
import 'package:ice_example/tcp_peer_transport.dart';
import 'package:ice_example/udp_peer_transport.dart';

/// Создаёт transport по режиму CLI и списку bind-интерфейсов.
Future<PeerTransport> createPeerTransport({
  required PeerTransportMode mode,
  required PeerBindConfig bind,
}) async {
  final hosts = await resolveBindHosts(bind);
  return switch (mode) {
    PeerTransportMode.udp => UdpPeerTransport.bind(hosts: hosts),
    PeerTransportMode.tcp => TcpPeerTransport.bind(hosts: hosts),
  };
}
