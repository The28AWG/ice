# RFC 8445 §6.1.3 — ICE State

> **Статус**: `done`
> **Код**: `lib/src/agent/ice_session_state.dart`
> **Тесты**: `test/spec/rfc_6_1_3_ice_state_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.1.3 | **Completed** if all checklists Completed | MUST |
| R2 | §6.1.3 | **Failed** if all checklists Failed | MUST |
| R3 | §6.1.3 | **Running** otherwise | MUST |
| R4 | §8.1.2 | All checklists Completed → ICE session Completed | MUST |
| R5 | §8.1.2 | All checklists Failed → ICE session Failed | MUST |

## Формула

```dart
IceSessionState computeIceState(List<Checklist> checklists) {
  if (checklists.every((c) => c.state == ChecklistState.completed)) {
    return IceSessionState.completed;
  }
  if (checklists.every((c) => c.state == ChecklistState.failed)) {
    return IceSessionState.failed;
  }
  return IceSessionState.running;
}
```

## Маппинг на код

| Метод | Файл |
|-------|------|
| `computeIceSessionState(checklistSet)` | `ice_session_state.dart` |
| `IceAgent.onChecklistStateChanged(...)` | `ice_agent.dart` |

## Чеклист для ИИ-ревью

```
[x] Агрегация по всему checklist set
[x] Mixed Running+Completed → Running
[x] IceSessionFailurePolicy.failOnAnyChecklistFailed (§8.1.2 R13)
[x] Не путать с pair state
```
