# RFC 8445 §9 — ICE Restarts

> **Статус**: `done`
> **Код**: `lib/src/restart/ice_restart.dart`
> **Тесты**: `test/spec/rfc_9_restart_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §9 | Restart MAY; flush all previous states кроме roles (с оговорками §6.1.1) | MUST |
| R2 | §9 | Restart MUST change both password **and** username fragment | MUST |
| R3 | §9 | New candidate set may overlap partially с текущим | MUST |
| R4 | §6.1.1 | Roles MUST NOT redetermine on restart unless full↔lite или role conflict | MUST |
| R5 | §9 | Только restart может: change data destinations, full↔lite switch | MUST |
| R6 | §9 | Data MAY continue on existing sessions during restart | MAY |

## Состояния для сброса

| Сущность | Действие при restart |
|----------|---------------------|
| Checklists | rebuild |
| Pair states | re-init Frozen |
| Valid lists | clear |
| Triggered queues | clear |
| Nominated flags | clear |
| Selected pairs | clear |
| ICE session state | → Running |
| Credentials | new ufrag/password |
| Roles | preserve (default) |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Initiate | `IceAgent.restart()` | `ice_restart.dart` |
| New credentials | `generateIceCredentials()` | `ice_credentials.dart` |
| Flush state | `resetIceState(...)` | `ice_restart.dart` |
| Role check | `mayRedetermineRoleOnRestart(...)` | `role_determination.dart` |
| Re-gather | `CandidateGatherer.gather()` | `candidate_gatherer.dart` |

## Граничные случаи

- Restart во время In-Progress checks — cancel all.
- Keepalives на старых selected pairs — stop, start on new.
- 3PCC role redetermination.
- Partial candidate reuse — не assume clean slate для адресов.

## Implementation status

- [x] `performIceRestart` orchestration
- [x] `rotateIceCredentials` — новые ufrag и password (R2)
- [x] State flush: checklists, valid lists, triggered queues, scheduler
- [x] `preservedSelectedPairs` для data during restart (R6, §12.1)
- [x] `resolveRoleOnRestart` / role preservation (R4)
- [x] `IceAgent.restart()` high-level wrapper (`ice_agent.dart`)
- [x] `collectInProgressPairs` / `cancelledInProgress` в outcome (§9)
- [x] `IceAgent.regatherCandidates` / `regatherLiteCandidates` (§9)
- [x] `IceAgent.restartAndRegather` — restart + full gather
- [x] `countOverlappingCandidateAddresses` — partial overlap допустим (R3)

## Чеклист для ИИ-ревью

```
[x] ufrag И password оба новые
[x] Roles не сбрасываются без criteria
[x] Valid/triggered/nominated cleared
[x] Не reuse old password
[x] Gathering re-triggered через `regatherCandidates`
[x] Partial overlap candidate addresses после regather (R3)
```
