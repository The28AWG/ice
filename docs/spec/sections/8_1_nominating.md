# RFC 8445 §8.1 — Nominating Pairs and Concluding ICE

> **Статус**: `done`
> **Код**: `lib/src/nomination/nomination_controller.dart`, `lib/src/nomination/ice_conclusion.dart`
> **Тесты**: `test/spec/rfc_8_1_nominating_test.dart`

## Нормативные требования

### §8.1.1 Nominating Pairs

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §8.1.1 | Controlling picks valid pair from valid list for nomination | MUST |
| R2 | §8.1.1 | Nomination = re-check with USE-CANDIDATE via triggered queue | MUST |
| R3 | §8.1.1 | MUST eventually pick one pair per component with USE-CANDIDATE | MUST |
| R4 | §8.1.1 | After successful nomination — MUST NOT nominate another pair for same component | MUST |
| R5 | §8.1.1 | Selected pair = nominated when checklist Completed | MUST |
| R6 | §8.1.1 | Aggressive nomination (5245): if multiple nominated, use highest priority | MUST |
| R7 | §10 | Agent MUST signal `ice2` option | MUST |

### §8.1.2 Updating States

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R8 | §8.1.2 | On nomination (Running): remove all pairs for same component from checklist + triggered queue | MUST |
| R9 | §8.1.2 | In-Progress pairs cancelled (no retransmit, wait timeout) | MUST |
| R10 | §8.1.2 | All components nominated + Running → checklist Completed | MUST |
| R11 | §8.1.2 | MUST keep responding to Binding requests after nomination | MUST |
| R12 | §8.1.2 | All checklists Completed → ICE session Completed | MUST |
| R13 | §8.1.2 | Checklist Failed → ICE session Failed (if no recovery) | MUST |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Pick pair | `selectPairForNomination(validList)` | `nomination_controller.dart` |
| Nominate | `nominatePair(pair)` → triggered + USE-CANDIDATE | `nomination_controller.dart` |
| Post-nomination cleanup | `onPairNominated(componentId)` | `ice_conclusion.dart` |
| Checklist complete | `markChecklistCompleted(...)` | `ice_conclusion.dart` |
| Session complete | `markIceSessionCompleted()` | `ice_conclusion.dart` |
| ice2 | `IceOptions.ice2` | `ice_options.dart` |

## Граничные случаи

- Stopping criterion для checks — local policy (вне RFC).
- Failed checklist но другие Running — controlling may continue.
- Lite controlled peer (§8.2) — упрощённое завершение.
- Data on any valid pair до nomination (§12.1).

## Примеры RFC §15

- §15.1: USE-CAND nomination flow в конце call flow.

## Implementation status

- [x] `selectPairForNomination` / `prepareNomination` (controlling only)
- [x] `onPairNominated` cleanup R8–R9 (checklist + triggered queue)
- [x] `concludeChecklistIfNominated` / `computeSessionStateAfterNomination` R10–R12
- [x] `IceOptions.ice2` + `resolveSelectedPair` для aggressive nomination R6
- [x] Тест: single nomination per component
- [x] `nextComponentForNomination` / multi-component nomination (R3)
- [x] `concludeChecklistSet` multi-stream (R10, R12)
- [x] USE-CANDIDATE через `TriggeredCheckEntry.nominate` + `ScheduledCheck.nominate`
- [x] `IceSessionFailurePolicy.failOnAnyChecklistFailed` (§8.1.2 R13)

## Чеклист для ИИ-ревью

```
[x] Только controlling вызывает nominatePair
[x] USE-CANDIDATE только на nomination re-check
[x] Controlled: nominated via §7.2.5.3.4 / §7.3.1.5 (response_handler)
[x] Не удалять pairs других components при nomination
[x] ice2 prevents aggressive nomination assumptions
```
