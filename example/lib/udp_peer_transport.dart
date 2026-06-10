import 'dart:io';
import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:ice_example/host_candidates.dart';
import 'package:ice_example/peer_transport.dart';

/// UDP-сокет, привязанный к одному host.
final class _UdpSocketBinding {
  const _UdpSocketBinding({required this.socket, required this.address});

  final RawDatagramSocket socket;
  final TransportAddress address;
}

/// UDP transport: datagram sockets + host-кандидаты.
final class UdpPeerTransport implements PeerTransport {
  UdpPeerTransport._({
    required List<_UdpSocketBinding> bindings,
    required this.candidates,
  }) : _bindings = bindings,
       listenAddress = bindings.first.address;

  final List<_UdpSocketBinding> _bindings;

  @override
  final List<Candidate> candidates;

  @override
  final TransportAddress listenAddress;

  @override
  TransportProtocol get protocol => TransportProtocol.udp;

  static Future<UdpPeerTransport> bind({
    required List<String> hosts,
    int port = 0,
    int componentId = 1,
  }) async {
    if (hosts.isEmpty) {
      throw ArgumentError.value(hosts, 'hosts', 'must not be empty');
    }
    final bindings = await _bindAllHosts(hosts, port: port);
    final listenPort = bindings.first.socket.port;
    return UdpPeerTransport._(
      bindings: bindings,
      candidates: buildHostCandidates(
        hosts: hosts,
        port: listenPort,
        protocol: TransportProtocol.udp,
        componentId: componentId,
      ),
    );
  }

  static Future<List<_UdpSocketBinding>> _bindAllHosts(
    List<String> hosts, {
    required int port,
  }) async {
    final bindings = <_UdpSocketBinding>[];
    var listenPort = port;
    for (var i = 0; i < hosts.length; i++) {
      final socket = await RawDatagramSocket.bind(
        InternetAddress(hosts[i]),
        i == 0 ? port : listenPort,
        reuseAddress: i > 0,
      );
      socket.readEventsEnabled = true;
      listenPort = socket.port;
      bindings.add(
        _UdpSocketBinding(
          socket: socket,
          address: TransportAddress(
            host: hosts[i],
            port: listenPort,
            protocol: TransportProtocol.udp,
          ),
        ),
      );
    }
    return bindings;
  }

  @override
  void start(void Function(InboundPacket packet) onInbound) {
    for (final binding in _bindings) {
      binding.socket.listen((event) {
        if (event != RawSocketEvent.read) {
          return;
        }
        final datagram = binding.socket.receive();
        if (datagram == null) {
          return;
        }
        onInbound(
          InboundPacket(
            bytes: datagram.data,
            source: TransportAddress(
              host: datagram.address.address,
              port: datagram.port,
              protocol: TransportProtocol.udp,
            ),
            destination: binding.address,
          ),
        );
      });
    }
  }

  @override
  Future<void> sendBytes(
    Uint8List bytes,
    TransportAddress destination, {
    TransportAddress? from,
  }) async {
    final binding = _bindingFor(from);
    binding.socket.send(
      bytes,
      InternetAddress(destination.host),
      destination.port,
    );
  }

  _UdpSocketBinding _bindingFor(TransportAddress? from) {
    if (from != null) {
      for (final binding in _bindings) {
        if (binding.address.host == from.host &&
            binding.address.port == from.port) {
          return binding;
        }
      }
    }
    return _bindings.first;
  }

  @override
  Future<void> close() async {
    for (final binding in _bindings) {
      binding.socket.close();
    }
  }
}
