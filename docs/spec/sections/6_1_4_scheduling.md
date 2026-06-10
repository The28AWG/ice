# RFC 8445 §6.1.4 — Scheduling Checks

> **Статус**: `done`
> **Код**: `lib/src/connectivity/check_scheduler.dart`, `lib/src/connectivity/triggered_check_queue.dart`
> **Тесты**: `test/spec/rfc_6_1_4_scheduling_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.1.4.1 | FIFO triggered-check queue per checklist; изначально пуста | MUST |
| R2 | §6.1.4.2 | После init pair states — сразу check в первом Running checklist | MUST |
| R3 | §6.1.4.2 | Каждый Ta — round-robin по Running checklists | MUST |
| R4 | §6.1.4.2 шаг 1 | Triggered queue non-empty → pop top, check, In-Progress, stop | MUST |
| R5 | §6.1.4.2 шаг 2 | Нет Waiting → unfreeze one Frozen per foundation (no Waiting/In-Progress с тем же foundation в set) | MUST |
| R6 | §6.1.4.2 шаг 3 | Waiting → highest priority pair (tie: lowest component ID), check, In-Progress | MUST |
| R7 | §6.1.4.2 шаг 4 | Нет пар → next Running checklist без ожидания Ta | MUST |
| R8 | §6.1.4.2 | Check: Binding от base local к remote candidate (§7.2.4) | MUST |
| R9 | §6.1.4.2 | Credentials: remote ufrag/password от peer; local ufrag свой | MUST |
| R10 | §6.1.4.2 | Только controlling agent может conclude ICE (§8) | MUST |

## Алгоритм Ta (псевдокод)

```
onTaFired():
  checklist = pickNextRunningChecklist(roundRobin)
  loop:
    if triggeredQueue.pop() -> pair: sendCheck(pair); return
    unfreezePairsIfNeeded(checklist)
    if waitingPair = pickHighestWaiting(checklist): sendCheck(); return
    checklist = nextRunningChecklist()
    if no more: return  // all exhausted
```

## Маппинг на код

| Компонент | Тип/метод | Файл |
|-----------|-----------|------|
| Triggered queue | `TriggeredCheckQueue` | `triggered_check_queue.dart` |
| Scheduler | `CheckScheduler.onTaTick()` | `check_scheduler.dart` |
| Unfreeze | `_unfreezeFoundation(...)` | `check_scheduler.dart` |
| Pick pair | `_pickWaitingPair(...)` | `check_scheduler.dart` |
| Send | делегат `ConnectivityChecker` | `connectivity_checker.dart` |

## Граничные случаи

- Несколько checklist'ов в set — fair round-robin.
- Все checklists без work — scheduler idle.
- Agent MAY terminate checks for checklist (local policy).

## Примеры RFC §15

- §15.1 шаги (9)–(12): первые connectivity checks.

## Implementation status

- [x] `IceAgent.pickNextConnectivityCheck` / `markConnectivityCheckInProgress`
- [x] `TriggeredCheckQueue` FIFO
- [x] `CheckScheduler` (`pickNextScheduledCheck`, `onTaTick`)
- [x] Шаги 1–4 покрыты unit-тестами
- [x] Round-robin checklists
- [x] Foundation unfreeze logic
- [x] `IceAgent.runInitialConnectivityCheck` / `runTaConnectivityCheck` (§6.1.4 + §14)

## Чеклист для ИИ-ревью

```
[x] Unfreeze смотрит весь checklist set, не один checklist
[x] Tie-break: lowest component ID при равном priority (§6.1.4.2 шаг 3)
[x] Не блокирует на sleep — `TaTimer` injectable (§14)
[x] Шаг 4 не ждёт следующий Ta — loop в `pickNextScheduledCheck`
[x] Round-robin между Running checklists (§6.1.4.2)
```
