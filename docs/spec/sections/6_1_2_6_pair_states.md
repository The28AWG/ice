# RFC 8445 §6.1.2.6 — Computing Candidate Pair States

> **Статус**: `done`
> **Код**: `lib/src/checklist/pair_state.dart`, `lib/src/checklist/pair_state_machine.dart`
> **Тесты**: `test/spec/rfc_6_1_2_6_pair_states_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.1.2.6 | Начальное состояние всех пар — **Frozen** | MUST |
| R2 | §6.1.2.6 | Все checklists → **Running** | MUST |
| R3 | §6.1.2.6 | Per foundation в checklist set: ровно одна пара → **Waiting** (first checklist in set order; lowest component ID, then highest priority) | MUST |
| R4 | §6.1.2.6 | Foundation уже Waiting в другом checklist → не unfreeze повторно | MUST |
| R5 | §6.1.2.6 | Переход Frozen→Waiting при unfreeze (см. §6.1.4 шаг 2) | MUST |
| R6 | §6.1.2.6 | Waiting→In-Progress при отправке check | MUST |
| R7 | §6.1.2.6 | In-Progress→Succeeded / Failed по результату check | MUST |
| R8 | §7.2.5.3.3 | Success: valid pair + check pair → Succeeded; unfreeze same foundation в set | MUST |

## Состояния (enum)

`Frozen` | `Waiting` | `InProgress` | `Succeeded` | `Failed`

## Маппинг на код

| Событие | Метод |
|---------|-------|
| Инициализация checklist set | `initializePairStates(ChecklistSet)` |
| Отправка check | `onCheckSent(CandidatePair)` |
| Успех | `onCheckSucceeded(CandidatePair, ValidPair)` |
| Провал | `onCheckFailed(CandidatePair, reason)` |

## Граничные случаи

- Несколько checklist'ов — Table 1 RFC (m1/m2/m3 × foundations).
- Tie-break unfreeze: lowest component ID, then highest priority.
- Повторный check на In-Progress паре.
- Peer-reflexive valid pair (§7.2.5.3.2) — влияет на Succeeded.

## Implementation status

- [x] `enum` PairState
- [x] `initializePairStates`
- [x] Переходы Waiting/InProgress/Succeeded/Failed
- [x] Unfreeze foundation on success (§7.2.5.3.3)

## Чеклист для ИИ-ревью

```
[x] Нет недокументированных переходов
[x] Foundation grouping корректна (Table 1, R4)
[x] Failed — терминальное состояние
[x] Succeeded не откатывается без restart
```
