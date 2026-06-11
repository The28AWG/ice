import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Нужно ли продлевать srflx/relay binding до завершения ICE.
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4),
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11)
/// (R10).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
bool shouldMaintainCandidateBinding({
  required CandidateType type,
  required IceSessionState sessionState,
}) {
  if (sessionState == IceSessionState.completed ||
      sessionState == IceSessionState.failed) {
    return false;
  }
  return type == CandidateType.serverReflexive || type == CandidateType.relayed;
}

/// Пора ли отправить binding refresh keepalive для кандидата.
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
bool shouldRefreshCandidateBinding({
  required DateTime lastRefreshAt,
  required DateTime now,
  required Duration refreshInterval,
}) => now.difference(lastRefreshAt) >= refreshInterval;
