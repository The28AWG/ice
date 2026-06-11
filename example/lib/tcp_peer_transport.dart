import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:ice_example/host_candidates.dart';
import 'package:ice_example/peer_transport.dart';
import 'package:ice_example/tcp_framing.dart';

/// TCP listen socket на одном host.
final class _TcpListenBinding {
  const _TcpListenBinding({required this.server, required this.address});

  final ServerSocket server;
  final TransportAddress address;
}

/// TCP transport: passive listen + framed STUN/data (RFC 5389 §12).
final class TcpPeerTransport implements PeerTransport {
  TcpPeerTransport._({
    required List<_TcpListenBinding> bindings,
    required this.candidates,
  }) : _bindings = bindings,
       listenAddress = bindings.first.address;

  final List<_TcpListenBinding> _bindings;
  final Map<String, Socket> _outbound = {};
  final Map<String, List<int>> _buffers = {};
  final List<StreamSubscription<Uint8List>> _subscriptions = [];
  void Function(InboundPacket packet)? _onInbound;

  @override
  final List<Candidate> candidates;

  @override
  final TransportAddress listenAddress;

  @override
  TransportProtocol get protocol => TransportProtocol.tcp;

  static Future<TcpPeerTransport> bind({
    required List<String> hosts,
    int port = 0,
    int componentId = 1,
  }) async {
    if (hosts.isEmpty) {
      throw ArgumentError.value(hosts, 'hosts', 'must not be empty');
    }
    final bindings = await _bindAllHosts(hosts, port: port);
    final listenPort = bindings.first.server.port;
    return TcpPeerTransport._(
      bindings: bindings,
      candidates: buildHostCandidates(
        hosts: hosts,
        port: listenPort,
        protocol: TransportProtocol.tcp,
        componentId: componentId,
      ),
    );
  }

  static Future<List<_TcpListenBinding>> _bindAllHosts(
    List<String> hosts, {
    required int port,
  }) async {
    final bindings = <_TcpListenBinding>[];
    var listenPort = port;
    for (var i = 0; i < hosts.length; i++) {
      final server = await ServerSocket.bind(
        InternetAddress(hosts[i]),
        i == 0 ? port : listenPort,
        shared: i > 0,
      );
      listenPort = server.port;
      bindings.add(
        _TcpListenBinding(
          server: server,
          address: TransportAddress(
            host: hosts[i],
            port: listenPort,
            protocol: TransportProtocol.tcp,
          ),
        ),
      );
    }
    return bindings;
  }

  @override
  void start(void Function(InboundPacket packet) onInbound) {
    _onInbound = onInbound;
    for (final binding in _bindings) {
      binding.server.listen((socket) {
        _attachSocket(
          socket: socket,
          destination: binding.address,
          source: TransportAddress(
            host: socket.remoteAddress.address,
            port: socket.remotePort,
            protocol: TransportProtocol.tcp,
          ),
        );
      });
    }
  }

  void _attachSocket({
    required Socket socket,
    required TransportAddress source,
    required TransportAddress destination,
  }) {
    final key = _peerKey(source);
    _outbound[key] = socket;
    final buffer = _buffers.putIfAbsent(key, () => <int>[]);
    final subscription = socket.listen(
      (chunk) {
        final handler = _onInbound;
        if (handler == null) {
          return;
        }
        feedTcpStunFrames(
          Uint8List.fromList(chunk),
          buffer,
          (frame) => handler(
            InboundPacket(
              bytes: frame,
              source: source,
              destination: destination,
            ),
          ),
        );
      },
      onDone: () {
        _outbound.remove(key);
        _buffers.remove(key);
      },
      onError: (_) {
        _outbound.remove(key);
        _buffers.remove(key);
      },
    );
    _subscriptions.add(subscription);
  }

  @override
  Future<void> sendBytes(
    Uint8List bytes,
    TransportAddress destination, {
    TransportAddress? from,
  }) async {
    final socket = await _socketFor(destination, from: from);
    socket.add(encodeTcpStunFrame(bytes));
    await socket.flush();
  }

  Future<Socket> _socketFor(
    TransportAddress destination, {
    TransportAddress? from,
  }) async {
    final key = _peerKey(destination);
    final existing = _outbound[key];
    if (existing != null) {
      return existing;
    }
    final localBinding = _bindingFor(from);
    final socket = await Socket.connect(
      destination.host,
      destination.port,
      sourceAddress: InternetAddress(localBinding.address.host),
    );
    _attachSocket(
      socket: socket,
      destination: localBinding.address,
      source: TransportAddress(
        host: destination.host,
        port: destination.port,
        protocol: TransportProtocol.tcp,
      ),
    );
    return socket;
  }

  _TcpListenBinding _bindingFor(TransportAddress? from) {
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
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    for (final socket in _outbound.values) {
      await socket.close();
    }
    for (final binding in _bindings) {
      await binding.server.close();
    }
  }

  String _peerKey(TransportAddress address) =>
      '${address.host}:${address.port}';
}
