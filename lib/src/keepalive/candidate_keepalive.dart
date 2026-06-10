import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Нужно ли продлевать srflx/relay binding до завершения ICE (§5.1.1.4, §11 R10).
bool shouldMaintainCandidateBinding({
  required CandidateType type,
  required IceSessionState sessionState,
}) {
  if (sessionState == IceSessionState.completed ||
      sessionState == IceSessionState.failed) {
    return false;
  }
  return type == CandidateType.serverReflexive ||
      type == CandidateType.relayed;
}

/// Пора ли отправить refresh keepalive для кандидата.
bool shouldRefreshCandidateBinding({
  required DateTime lastRefreshAt,
  required DateTime now,
  required Duration refreshInterval,
}) =>
    now.difference(lastRefreshAt) >= refreshInterval;
