# RFC 8445 §14 — Setting Ta and RTO

> **Статус**: `done`
> **Код**: `lib/src/connectivity/ta_rto.dart`, `lib/src/gathering/gather_scheduler.dart`
> **Тесты**: `test/spec/rfc_14_ta_rto_test.dart`, `test/spec/rfc_14_ta_timer_test.dart`, `test/spec/rfc_14_global_pacing_test.dart`

## Нормативные требования

### §14.2 Ta

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §14.2 | Default Ta SHOULD 50ms | SHOULD |
| R2 | §14.2 | Non-default Ta MUST be signaled; both use max(proposed) | MUST |
| R3 | §14.2 | Global pacing: all agents combined MUST NOT exceed 1 tx / 5ms | MUST |

### §14.3 RTO

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R4 | §14.3 | Gathering: `RTO = MAX(500ms, Ta × Num-Of-Cands)` | SHOULD |
| R5 | §14.3 | Checks: `RTO = MAX(500ms, Ta × N × (Num-Waiting + Num-In-Progress))` | SHOULD |
| R6 | §14.3 | RTO MUST NOT < 500ms | MUST |
| R7 | §14.3 | RTO varies per transaction as Waiting/In-Progress change | MUST |
| R8 | §14.1 | First packet of every check before retransmit (RTO scales with N) | implicit |

### Связь с другими разделами

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R9 | §5.1.1.2 | Gathering tx paced by Ta | SHOULD |
| R10 | §6.1.4.2 | Connectivity checks paced by Ta | MUST |

## Формулы

```dart
int gatheringRto(Duration ta, int numSrflxRelayCandidates) =>
    max(500, ta.inMilliseconds * numSrflxRelayCandidates);

int checkRto(Duration ta, int totalChecksN, int waiting, int inProgress) =>
    max(500, ta.inMilliseconds * totalChecksN * (waiting + inProgress));
```

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Ta resolve | `resolveTa(local, remote)` | `ta_rto.dart` |
| Gathering RTO | `computeGatheringRto(...)` | `ta_rto.dart` |
| Check RTO | `computeCheckRto(...)` | `ta_rto.dart` |
| Global 5ms cap | `GlobalPacingLimiter` | `global_pacing.dart` |
| Ta timer | `TaTimer` | `ta_timer.dart` |

## Граничные случаи

- Num-Of-Cands = только srflx + relay (не host).
- N = total connectivity checks to perform.
- Waiting=In-Progress=0 → RTO = 500ms minimum.
- Concurrent ICE agents in one process — global 5ms limit.

## Implementation status

- [x] `resolveTa` with max(local, remote)
- [x] `computeGatheringRto` / `computeCheckRto`
- [x] Min RTO 500ms guard
- [x] `GlobalPacingLimiter` (5ms cap)
- [x] `TaTimer` — injectable clock, без dart:async Timer
- [x] `ConnectivityRtoTracker` — per-transaction RTO (§14.3)
- [x] `IceAgent.runInitialConnectivityCheck` / `runTaConnectivityCheck` / `applyRtoTimeouts`
- [x] Unit tests с fixed inputs

## Чеклист для ИИ-ревью

```
[x] RTO recalculated per transaction (`ConnectivityRtoTracker.register`)
[x] 500ms floor everywhere
[x] Ta default 50ms
[x] Global 5ms limit — `GlobalPacingLimiter` (§14.2 R3)
[x] Fake clock tests, no real delays
```
