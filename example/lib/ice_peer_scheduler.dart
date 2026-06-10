import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:ice_example/ice_peer_bootstrap.dart';
import 'package:ice_example/ice_peer_scheduler_context.dart';

void beginPeerChecks({
  required IcePeerSchedulerContext context,
  required IceParameters peer,
  required Future<void> Function({bool runInitial}) tick,
}) {
  context.setState(
    beginPeerConnectivityChecks(
      state: context.getState(),
      remoteCandidates: peer.candidates,
    ),
  );
  context.scheduler.checksStarted = true;
  unawaited(tick(runInitial: true));
  context.logger.info(
    'Connectivity checks started (role: ${context.getState().localRole.name})',
  );
}

Future<void> tickPeerScheduler({
  required IcePeerSchedulerContext context,
  bool runInitial = false,
}) async {
  if (!context.scheduler.checksStarted) {
    return;
  }
  final now = DateTime.now();
  _applyRtoTimeouts(context: context, now: now);

  final input = AgentConnectivityCheckInput(
    state: context.getState(),
    checker: context.checker,
    remoteCredentials: context.timers.remoteCredentials,
    taTimer: context.timers.taTimer,
    rtoTracker: context.timers.rtoTracker,
    now: now,
  );

  if (runInitial) {
    await _runInitialCheck(context: context, input: input);
    return;
  }

  if (!context.timers.taTimer.isDue(now)) {
    unawaited(sendPeerGreeting(context: context));
    return;
  }

  await _runTaTick(context: context, input: input);
}

void _applyRtoTimeouts({
  required IcePeerSchedulerContext context,
  required DateTime now,
}) {
  context.setState(
    IceAgent.scheduling.applyRtoTimeouts(
      state: context.getState(),
      rtoTracker: context.timers.rtoTracker,
      now: now,
      checker: context.checker,
    ),
  );
}

Future<void> _runInitialCheck({
  required IcePeerSchedulerContext context,
  required AgentConnectivityCheckInput input,
}) async {
  final initial =
      await IceAgent.scheduling.runInitialConnectivityCheck(input);
  if (initial != null) {
    context.setState(initial.state);
  }
}

Future<void> _runTaTick({
  required IcePeerSchedulerContext context,
  required AgentConnectivityCheckInput input,
}) async {
  final result = await IceAgent.scheduling.runTaConnectivityCheck(input);
  context.setState(result.state);
  if (result.pacingDelay > Duration.zero) {
    return;
  }
  await sendPeerGreeting(context: context);
}

Future<void> sendPeerGreeting({
  required IcePeerSchedulerContext context,
}) async {
  final path = IceAgent.transport.resolveDataSendPath(
    state: context.getState(),
    streamId: demoStreamId,
    componentId: 1,
    iceOptions: {IceParameters.ice2Option},
  );
  if (path == null || context.scheduler.greetingSent) {
    return;
  }
  final text = context.isInitiator
      ? 'Hello from caller!'
      : 'Hello from answerer!';
  await context.transport.sendBytes(
    Uint8List.fromList(utf8.encode(text)),
    path.destination,
    from: path.source,
  );
  context.scheduler.greetingSent = true;
  context.logger.info(
    'Sent direct ${context.transport.protocol.name}: '
    '"$text" → ${path.destination}',
  );
  context.onDone();
}

Future<void> waitForPeerDataExchange({
  required bool Function() isDone,
  required TransportProtocol protocol,
}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (!isDone() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  if (!isDone()) {
    throw StateError(
      'Timed out waiting for direct ${protocol.name} data exchange',
    );
  }
}
