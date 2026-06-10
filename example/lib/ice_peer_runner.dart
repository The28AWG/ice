import 'dart:async';

import 'package:ice/ice.dart';
import 'package:ice_example/ice_peer.dart';
import 'package:ice_example/ice_peer_bootstrap.dart';
import 'package:ice_example/ice_peer_exchange.dart';
import 'package:ice_example/ice_peer_packet_factory.dart';
import 'package:ice_example/ice_peer_packets.dart';
import 'package:ice_example/ice_peer_scheduler.dart';
import 'package:ice_example/ice_peer_scheduler_context.dart';
import 'package:ice_example/peer_transport.dart';

/// Сессия ICE peer: mutable state.
final class IcePeerSession {
  IcePeerSession({
    required this.peer,
    required this.state,
    required this.timers,
    required this.checker,
    required this.scheduler,
    required this.packets,
  });

  final IcePeer peer;
  IceAgentState state;
  IcePeerTimers timers;
  final ConnectivityChecker checker;
  final IcePeerSchedulerState scheduler;
  IcePeerPacketHandler packets;
  var done = false;
}

Future<void> runIcePeer(IcePeer peer) async {
  final session = _createSession(peer);
  peer.transport.start((packet) => _onInbound(session, packet));
  final tickTimer = Timer.periodic(
    const Duration(milliseconds: 20),
    (_) => unawaited(_tick(session)),
  );

  await peer.signaling.waitFor('peer_ready');
  await _exchange(session);
  await waitForPeerDataExchange(
    isDone: () => session.done,
    protocol: peer.transport.protocol,
  );
  await _shutdown(peer, tickTimer);
}

({IceAgentState state, IcePeerTimers timers, ConnectivityChecker checker})
    _createPeerRuntime(IcePeer peer) {
  final credentials = IceCredentials.generate();
  final localParams = prepareLocalIceParametersForExchange(
    IceExchangePrepareOptions(
      gathered: peer.transport.candidates,
      implementation: IceImplementation.full,
      credentials: credentials,
      options: {IceParameters.ice2Option},
    ),
  );
  return (
    state: createPeerInitialState(
      isInitiator: peer.isInitiator,
      localCandidates: peer.transport.candidates,
      credentials: credentials,
    ),
    timers: createPeerTimers(local: localParams),
    checker: ConnectivityChecker(
      send: (request) => peer.transport.sendBytes(
            request.packet,
            request.to,
            from: request.from,
          ),
    ),
  );
}

IcePeerSession _createSession(IcePeer peer) {
  final runtime = _createPeerRuntime(peer);
  late final IcePeerSession session;
  session = IcePeerSession(
    peer: peer,
    state: runtime.state,
    timers: runtime.timers,
    checker: runtime.checker,
    scheduler: IcePeerSchedulerState(checksStarted: false, greetingSent: false),
    packets: createIcePeerPacketHandler(
      IcePeerPacketFactoryContext(
        getState: () => session.state,
        setState: (next) => session.state = next,
        checker: runtime.checker,
        timers: runtime.timers,
        onReceived: (text) => _onAppData(peer, session, text),
      ),
    ),
  );
  return session;
}

Future<void> _exchange(IcePeerSession session) async {
  final peer = session.peer;
  final localParams = prepareLocalIceParametersForExchange(
    IceExchangePrepareOptions(
      gathered: peer.transport.candidates,
      implementation: IceImplementation.full,
      credentials: session.state.localCredentials,
    ),
  );
  final result = peer.isInitiator
      ? await runCallerExchange(
          logger: peer.logger,
          signaling: peer.signaling,
          transport: peer.transport,
          localParams: localParams,
        )
      : await runAnswererExchange(
          logger: peer.logger,
          signaling: peer.signaling,
          transport: peer.transport,
          localParams: localParams,
        );
  session.state = result.state;
  _applyPeer(session, result.peer);
  beginPeerChecks(
    context: _schedulerContext(session),
    peer: result.peer,
    tick: ({runInitial = false}) => _tick(session, runInitial: runInitial),
  );
}

void _applyPeer(IcePeerSession session, IceParameters peer) {
  session.timers = createPeerTimers(
    local: prepareLocalIceParametersForExchange(
      IceExchangePrepareOptions(
        gathered: session.state.localCandidates,
        implementation: IceImplementation.full,
        credentials: session.state.localCredentials,
      ),
    ),
    remote: peer,
  );
  session.scheduler
    ..checksStarted = false
    ..greetingSent = false;
  session.packets = createIcePeerPacketHandler(
    IcePeerPacketFactoryContext(
      getState: () => session.state,
      setState: (next) => session.state = next,
      checker: session.checker,
      timers: session.timers,
      onReceived: (text) => _onAppData(session.peer, session, text),
    ),
  );
}

IcePeerSchedulerContext _schedulerContext(IcePeerSession session) =>
    IcePeerSchedulerContext(
      scheduler: session.scheduler,
      getState: () => session.state,
      setState: (next) => session.state = next,
      checker: session.checker,
      timers: session.timers,
      logger: session.peer.logger,
      transport: session.peer.transport,
      isInitiator: session.peer.isInitiator,
      onDone: () => session.done = true,
    );

Future<void> _tick(IcePeerSession session, {bool runInitial = false}) =>
    tickPeerScheduler(
      context: _schedulerContext(session),
      runInitial: runInitial,
    );

void _onAppData(IcePeer peer, IcePeerSession session, String text) {
  peer.logger.info('Received direct ${peer.transport.protocol.name}: "$text"');
  session.done = true;
}

void _onInbound(IcePeerSession session, InboundPacket packet) {
  session.packets.handle(
    packet: packet.bytes,
    source: packet.source,
    receivedOn: packet.destination,
  );
}

Future<void> _shutdown(IcePeer peer, Timer tickTimer) async {
  tickTimer.cancel();
  await peer.transport.close();
  await peer.signaling.close();
  peer.logger.info('Done');
}
