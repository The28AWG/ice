# RFC 8445 §8.3 — Freeing Candidates

> **Статус**: `done`
> **Код**: `lib/src/agent/candidate_lifecycle.dart`
> **Тесты**: `test/spec/rfc_8_3_freeing_candidates_test.dart`

## Нормативные требования

### §8.3.1 Full

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §8.3.1 | Checklist Completed → wait 3s → cease checks on non-selected | SHOULD |
| R2 | §8.3.1 | Free local candidate when no ICE session uses it | MUST |
| R3 | §8.3.1 | Srflx freed implicitly by stopping keepalive | MUST |
| R4 | §5.1.1.4 | Stop srflx/relay keepalive when ICE done | MUST |

### §8.3.2 Lite

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R5 | §8.3.2 | Free non-selected when ICE Completed for all sessions | MUST |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Schedule free | `scheduleCandidateRelease` | `candidate_release_scheduler.dart` |
| Grace tick | `tickCandidateRelease` | `candidate_release_scheduler.dart` |
| 3s delay | `postCompleteGracePeriod` | `candidate_lifecycle.dart` |
| Forking | `CandidateSessionRegistry` | `candidate_session_registry.dart` |

## Implementation status

- [x] `postCompleteGracePeriod` = 3s
- [x] `canCeaseChecksOnCandidate` (§8.3.1)
- [x] `canReleaseLocalCandidate` / `canReleaseLiteCandidate`
- [x] `candidatesEligibleForRelease` — srflx skip
- [x] `scheduleCandidateRelease` + `CandidateReleaseScheduler` (injectable clock)
- [x] `tickCandidateRelease` — cease checks + releasable после grace
- [x] Forking: `CandidateSessionRegistry` per-candidate session count

## Чеклист для ИИ-ревью

```
[x] 3 second grace period constant
[x] Forking: candidate used by multiple sessions
[x] Cancel in-progress per 8.1.2 (ice_conclusion)
```
