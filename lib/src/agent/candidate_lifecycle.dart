import 'package:ice/src/agent/candidate_session_registry.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/checklist_state.dart';

/// Grace period после Completed перед cease checks (§8.3.1).
const postCompleteGracePeriod = Duration(seconds: 3);

/// Можно прекратить checks на local candidate (§8.3.1).
bool canCeaseChecksOnCandidate({
  required Candidate local,
  required CandidatePair? selectedPair,
  required bool gracePeriodElapsed,
  required ChecklistState checklistState,
}) {
  if (checklistState != ChecklistState.completed || !gracePeriodElapsed) {
    return false;
  }
  if (selectedPair == null) {
    return true;
  }
  return local != selectedPair.local;
}

/// Можно освободить local candidate (§8.3.1).
bool canReleaseLocalCandidate({
  required Candidate candidate,
  required Set<Candidate> selectedLocals,
  required int activeIceSessionCount,
  CandidateSessionRegistry? sessionUses,
}) {
  if (sessionUses != null) {
    return sessionUses.activeSessions(candidate) == 0;
  }
  if (activeIceSessionCount == 0) {
    return true;
  }
  return !selectedLocals.contains(candidate);
}

/// Srflx освобождается неявно при остановке keepalive (§8.3.1).
///
/// RFC 8445
/// [§8.3.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.3.1).
///
/// Spec: `docs/spec/sections/8_3_freeing_candidates.md`.
/// Tests: `test/spec/rfc_8_3_freeing_candidates_test.dart`.
bool releaseServerReflexiveByKeepaliveStop(CandidateType type) =>
    type == CandidateType.serverReflexive;

/// Lite: освобождение не-selected после Completed всех сессий (§8.3.2).
bool canReleaseLiteCandidate({
  required Candidate candidate,
  required Set<Candidate> selectedLocals,
  required bool allSessionsCompleted,
}) {
  if (!allSessionsCompleted) {
    return false;
  }
  return !selectedLocals.contains(candidate);
}

/// Контекст eligibility для release (§8.3).
final class CandidateReleaseEligibility {
  const CandidateReleaseEligibility({
    required this.localCandidates,
    required this.selectedLocals,
    required this.activeIceSessionCount,
    required this.liteImplementation,
    required this.allSessionsCompleted,
    this.sessionUses,
  });

  final List<Candidate> localCandidates;
  final Set<Candidate> selectedLocals;
  final int activeIceSessionCount;
  final bool liteImplementation;
  final bool allSessionsCompleted;
  final CandidateSessionRegistry? sessionUses;
}

/// Кандидаты, готовые к release (§8.3).
List<Candidate> candidatesEligibleForRelease(
  CandidateReleaseEligibility context,
) {
  final result = <Candidate>[];
  for (final candidate in context.localCandidates) {
    if (releaseServerReflexiveByKeepaliveStop(candidate.type)) {
      continue;
    }
    final eligible = context.liteImplementation
        ? canReleaseLiteCandidate(
            candidate: candidate,
            selectedLocals: context.selectedLocals,
            allSessionsCompleted: context.allSessionsCompleted,
          )
        : canReleaseLocalCandidate(
            candidate: candidate,
            selectedLocals: context.selectedLocals,
            activeIceSessionCount: context.activeIceSessionCount,
            sessionUses: context.sessionUses,
          );
    if (eligible) {
      result.add(candidate);
    }
  }
  return result;
}
