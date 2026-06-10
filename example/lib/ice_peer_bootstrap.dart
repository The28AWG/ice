import 'package:ice/ice.dart';

const demoStreamId = 'demo';

/// Таймеры и credentials peer после обмена параметрами.
final class IcePeerTimers {
  const IcePeerTimers({
    required this.taTimer,
    required this.rtoTracker,
    required this.remoteCredentials,
  });

  final TaTimer taTimer;
  final ConnectivityRtoTracker rtoTracker;
  final IceCredentials remoteCredentials;
}

IcePeerTimers createPeerTimers({
  required IceParameters local,
  IceParameters? remote,
}) {
  final ta = resolveTa(local: local.pacingTa, remote: remote?.pacingTa);
  return IcePeerTimers(
    taTimer: TaTimer(ta: ta),
    rtoTracker: ConnectivityRtoTracker(ta: ta),
    remoteCredentials: remote?.credentials ??
        const IceCredentials(usernameFragment: 'pending', password: 'pending'),
  );
}

IceAgentState createPeerInitialState({
  required bool isInitiator,
  required List<Candidate> localCandidates,
  required IceCredentials credentials,
  IceImplementation peerImplementation = IceImplementation.full,
}) =>
    IceAgent.bootstrap.createInitialState(
      IceAgentConfig(
        streamIds: const [demoStreamId],
        localImplementation: IceImplementation.full,
        peerImplementation: peerImplementation,
        isInitiator: isInitiator,
        localCandidates: localCandidates,
        credentials: credentials,
      ),
    );

IceAgentState beginPeerConnectivityChecks({
  required IceAgentState state,
  required List<Candidate> remoteCandidates,
}) =>
    IceAgent.bootstrap.beginConnectivityChecks(
      state: state,
      remoteByStream: {demoStreamId: remoteCandidates},
    );
