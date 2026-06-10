# RFC 8445 §6.1.2.1 — Checklist State

> **Статус**: `done`
> **Код**: `lib/src/checklist/checklist_state.dart`
> **Тесты**: `test/spec/rfc_6_1_2_1_checklist_state_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.1.2.1 | Initial state: **Running** | MUST |
| R2 | §6.1.2.1 | **Completed**: nominated pair for each component | MUST |
| R3 | §6.1.2.1 | **Failed**: no valid pair per component; all pairs Failed or Succeeded; ≥1 component all Failed | MUST |
| R4 | §7.2.5.4 | Failed: all pairs terminal, no valid pair per component → Failed | MUST |
| R5 | §7.2.5.4 | Succeeded: valid pair per component in valid list → Succeeded | MUST |
| R6 | §8.1.2 | Running + all components nominated → Completed | MUST |

## Состояния

`Running` | `Completed` | `Failed`

## Маппинг на код

| Событие | Метод | Файл |
|---------|-------|------|
| Init | `ChecklistState.running` | `checklist_state.dart` |
| Recompute | `updateChecklistState(checklist, validList)` | `checklist_state.dart` |
| On nomination | `onComponentNominated(...)` | `checklist_state.dart` |

## Связь с другими spec

- Pair states: `6_1_2_6_pair_states.md`
- Response updates: `7_2_5_response.md` R12
- Conclusion: `8_1_nominating.md` R10

## Чеклист для ИИ-ревью

```
[x] Completed требует nominated, не только Succeeded pairs
[x] Failed vs Running — не путать с ICE session Failed
[x] Один checklist per data stream (см. `6_1_2_2_forming_pairs.md`)
```
