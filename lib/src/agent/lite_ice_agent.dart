import 'package:ice/src/agent/peer_ice_verify.dart';
import 'package:ice/src/agent/role_determination.dart';
import 'package:ice/src/nomination/lite_ice_conclusion.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_parameters.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Состояние lite ICE-агента (§6.2).
///
/// RFC 8445
/// [§6.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.2).
///
/// Spec: `docs/spec/sections/6_2_lite_processing.md`.
/// Tests: `test/spec/rfc_6_2_lite_processing_test.dart`.
final class LiteIceAgentState {
  const LiteIceAgentState({
    required this.role,
    required this.peerImplementation,
    required this.sessionState,
    this.peerSupportsIce = true,
  });

  final IceRole role;
  final IceImplementation peerImplementation;
  final IceSessionState sessionState;
  final bool peerSupportsIce;

  /// Копия с переопределёнными полями.
  LiteIceAgentState copyWith({
    IceRole? role,
    IceImplementation? peerImplementation,
    IceSessionState? sessionState,
    bool? peerSupportsIce,
  }) => LiteIceAgentState(
    role: role ?? this.role,
    peerImplementation: peerImplementation ?? this.peerImplementation,
    sessionState: sessionState ?? this.sessionState,
    peerSupportsIce: peerSupportsIce ?? this.peerSupportsIce,
  );

  /// Peer реализует lite ICE (§6.2).
  bool get peerIsLite => peerImplementation == IceImplementation.lite;

  /// Lite не отправляет connectivity checks (§6.2, §7).
  bool get skipsOutboundChecks => true;
}

/// Lite ICE agent — processing без checklist scheduler (§6.2).
///
/// RFC 8445
/// [§6.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.2).
///
/// Spec: `docs/spec/sections/6_2_lite_processing.md`.
/// Tests: `test/spec/rfc_6_2_lite_processing_test.dart`.
final class LiteIceAgent {
  const LiteIceAgent();

  /// Verify peer ICE из signaling exchange (§6.2).
  PeerIceVerifyResult verifyPeerExchange(IceParameters peer) =>
      verifyPeerIceSupport(peer);

  /// Инициализация после verify peer exchange (§6.2).
  LiteIceAgentState createStateFromPeerExchange({
    required bool isInitiator,
    required IceParameters peerParameters,
  }) {
    requirePeerIceSupport(peerParameters);
    return createState(
      isInitiator: isInitiator,
      peerImplementation: peerParameters.implementation,
      peerSupportsIce: true,
    );
  }

  /// Инициализация: роль (verify — через [createStateFromPeerExchange]).
  LiteIceAgentState createState({
    required bool isInitiator,
    required IceImplementation peerImplementation,
    required bool peerSupportsIce,
  }) {
    final role = determineInitialRole(
      localImplementation: IceImplementation.lite,
      peerImplementation: peerImplementation,
      isInitiator: isInitiator,
    );
    return LiteIceAgentState(
      role: role,
      peerImplementation: peerImplementation,
      sessionState: IceSessionState.running,
      peerSupportsIce: peerSupportsIce,
    );
  }

  /// Lite controlling + lite peer: выбор пары из exchange (§6.2).
  LiteConclusionOutcome? concludeLiteToLiteIfReady({
    required LiteIceAgentState state,
    required String streamId,
    required List<Candidate> local,
    required List<Candidate> remote,
  }) {
    if (!state.peerSupportsIce ||
        !state.peerIsLite ||
        state.role != IceRole.controlling) {
      return null;
    }
    return concludeLiteToLite(
      streamId: streamId,
      local: local,
      remote: remote,
      localRole: state.role,
    );
  }

  /// ICE state остаётся Running до §8.2 (§6.1.1 lite+full).
  IceSessionState sessionStateForLiteFull(LiteIceAgentState state) {
    assert(!state.peerIsLite, 'lite+lite uses §8.2, not lite+full path');
    return IceSessionState.running;
  }
}
