import 'package:ice/src/agent/candidate_lifecycle.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';

/// Результат tick освобождения кандидатов (§8.3).
///
/// RFC 8445
/// [§8.3](https://datatracker.ietf.org/doc/html/rfc8445#section-8.3).
///
/// Spec: `docs/spec/sections/8_3_freeing_candidates.md`.
/// Tests: `test/spec/rfc_8_3_freeing_candidates_test.dart`.
final class CandidateReleaseTickResult {
  const CandidateReleaseTickResult({
    this.ceaseChecks = const [],
    this.releasable = const [],
  });

  final List<Candidate> ceaseChecks;
  final List<Candidate> releasable;
}

/// Injectable grace-period scheduler без dart:async Timer (§8.3.1).
///
/// RFC 8445
/// [§8.3.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.3.1).
///
/// Tests: `test/spec/rfc_8_3_freeing_candidates_test.dart`.
final class CandidateReleaseScheduler {
  DateTime? _completedAt;

  /// Запланирован ли grace-period после Completed (§8.3.1).
  bool get isScheduled => _completedAt != null;

  /// Фиксирует момент перехода checklist в Completed (§8.3.1).
  void markChecklistCompleted(DateTime now) {
    _completedAt ??= now;
  }

  /// Сбрасывает grace-period при уходе из Completed (§8.3.1).
  void clearSchedule() {
    _completedAt = null;
  }

  /// Истёк ли grace-period 3s после Completed (§8.3.1).
  bool gracePeriodElapsed(DateTime now) {
    final at = _completedAt;
    if (at == null) {
      return false;
    }
    return now.difference(at) >= postCompleteGracePeriod;
  }
}

/// Планирует release после Completed + 3s (§8.3.1).
///
/// RFC 8445
/// [§8.3.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.3.1).
///
/// Tests: `test/spec/rfc_8_3_freeing_candidates_test.dart`.
void scheduleCandidateRelease({
  required CandidateReleaseScheduler scheduler,
  required ChecklistState checklistState,
  required DateTime now,
}) {
  if (checklistState == ChecklistState.completed) {
    scheduler.markChecklistCompleted(now);
    return;
  }
  scheduler.clearSchedule();
}

/// Tick освобождения кандидатов (§8.3); [eligibility] общий с
/// [candidatesEligibleForRelease].
///
/// RFC 8445
/// [§8.3](https://datatracker.ietf.org/doc/html/rfc8445#section-8.3).
///
/// Tests: `test/spec/rfc_8_3_freeing_candidates_test.dart`.
final class CandidateReleaseTick {
  const CandidateReleaseTick({
    required this.scheduler,
    required this.now,
    required this.eligibility,
    required this.selectedPair,
    required this.checklistState,
  });

  final CandidateReleaseScheduler scheduler;
  final DateTime now;
  final CandidateReleaseEligibility eligibility;
  final CandidatePair? selectedPair;
  final ChecklistState checklistState;
}

/// Tick: cease checks и releasable candidates (§8.3).
///
/// RFC 8445
/// [§8.3](https://datatracker.ietf.org/doc/html/rfc8445#section-8.3).
///
/// Tests: `test/spec/rfc_8_3_freeing_candidates_test.dart`.
CandidateReleaseTickResult tickCandidateRelease(CandidateReleaseTick tick) {
  final grace = tick.scheduler.gracePeriodElapsed(tick.now);
  final cease = <Candidate>[];
  for (final local in tick.eligibility.localCandidates) {
    if (canCeaseChecksOnCandidate(
      local: local,
      selectedPair: tick.selectedPair,
      gracePeriodElapsed: grace,
      checklistState: tick.checklistState,
    )) {
      cease.add(local);
    }
  }

  return CandidateReleaseTickResult(
    ceaseChecks: cease,
    releasable: candidatesEligibleForRelease(tick.eligibility),
  );
}
