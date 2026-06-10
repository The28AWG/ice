# RFC 8445 §7.3.1.4 — Triggered Checks

> **Статус**: `done`
> **Код**: `lib/src/connectivity/triggered_check_handler.dart`
> **Тесты**: `test/spec/rfc_7_3_1_4_triggered_checks_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §7.3.1.4 | Construct pair: local = recv address (host/relay, never srflx); remote = source of request | MUST |
| R2 | §7.3.1.4 | Pair on checklist + Succeeded → nothing | MUST |
| R3 | §7.3.1.4 | Pair on checklist + In-Progress → cancel tx, enqueue triggered, Waiting | MUST |
| R4 | §7.3.1.4 | Pair on checklist + Waiting/Frozen/Failed → enqueue triggered, Waiting | MUST |
| R5 | §7.3.1.4 | Pair not on checklist → insert by priority, Waiting, enqueue triggered | MUST |
| R6 | §7.3.1.4 | Triggered check built per §7.2.4 | MUST |
| R7 | §7.3.1.4 | Remote ufrag = part after `:` in received USERNAME | MUST |
| R8 | §7.3.1.3 | Unknown remote source → learn remote prflx (связанная процедура) | MUST |

## Процедура (server side, full)

1. Принять Binding request (§7.3).
2. Learn remote prflx если нужно (§7.3.1.3).
3. Construct pair (§7.3.1.4).
4. Lookup в checklist → действие по state.
5. Enqueue в triggered-check queue.
6. Scheduler отправит при следующем Ta (§6.1.4).

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Entry | `onBindingRequestReceived(...)` | `stun_server_handler.dart` |
| Construct pair | `constructTriggeredPair(...)` | `triggered_check_handler.dart` |
| State dispatch | `scheduleTriggeredCheck(...)` | `triggered_check_handler.dart` |
| Cancel in-progress | `cancelInProgressCheck(...)` | `connectivity_checker.dart` |
| Enqueue | `TriggeredCheckQueue.enqueue(...)` | `triggered_check_queue.dart` |

## Граничные случаи

- Request через TURN relay → local = relayed candidate.
- Failed → Waiting может изменить checklist state.
- Duplicate enqueue — idempotent или dedupe.
- Forking: несколько remote ufrag/password sets.

## Примеры RFC §15

- §15.1: (9) R sends check, dropped; (10) L triggered check to R.

## Implementation status

- [x] `constructTriggeredPair`
- [x] State machine R2–R5 (`scheduleTriggeredCheck`)
- [x] In-Progress cancellation flag (`cancelInProgress`)
- [x] Remote ufrag parsing (`parseRemoteUsernameFragment`)
- [x] Integration с `TriggeredCheckQueue` + scheduler
- [x] `cancelInProgressCheck` в ConnectivityChecker (`in_flight_check_registry.dart`)
- [x] RTO timeout не → Failed для cancelled check (`applyAgentRtoTimeouts`)
- [x] Wiring через `handleAgentIncomingBinding` + `cancelledInProgressPairs`

## Чеклист для ИИ-ревью

```
[x] Local candidate never srflx
[x] Cancel = no retransmit, wait timeout
[x] Failed→Waiting triggers checklist re-eval
[x] Pair priority computed before insert
```
