# RFC 8445 §5.1.2 / §5.1.2.1 — Prioritizing Candidates

> **Статус**: `done`
> **Код**: `lib/src/gathering/candidate_priority.dart`
> **Тесты**: `test/spec/rfc_5_1_2_1_priority_formula_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §5.1.2 | Priority уникален per candidate; 1..(2³¹-1); выше = важнее | MUST |
| R2 | §5.1.2.1 | `priority = 2²⁴×typePref + 2⁸×localPref + (256 - componentId)` | MUST |
| R3 | §5.1.2.1 | typePref: 0..126; одинаков для одного type; разный между types | MUST |
| R4 | §5.1.2.1 | prflx typePref MUST > srflx typePref | MUST |
| R5 | §5.1.2.1 | localPref: 0..65535; уникален при одном type на component | MUST |
| R6 | §5.1.2.1 | componentId: 1..256 | MUST |
| R7 | §5.1.2.2 | RECOMMENDED typePref: host=126, prflx=110, srflx=100, relay=0 | RECOMMENDED |
| R8 | §5.1.2.2 | Single IP → localPref SHOULD 65535 | SHOULD |

## Формула

```dart
// typePreference, localPreference — int
// componentId — 1..256
priority = (1 << 24) * typePreference
         + (1 << 8) * localPreference
         + (256 - componentId);
```

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Формула | `computeCandidatePriority(...)` | `candidate_priority.dart` |
| Defaults | `TypePreferenceDefaults` | `candidate_priority.dart` |
| Config | `PriorityConfig` | `priority_config.dart` |

## Граничные случаи

- Multihomed: уникальный localPref на каждый host candidate одного type.
- Dual-stack: localPref по RFC 8421.
- Несколько TURN: уникальный localPref per server.

## Implementation status

- [x] `computeCandidatePriority`
- [x] `TypePreferenceDefaults` с RECOMMENDED значениями
- [x] Валидация диапазонов (throw `IceException` при нарушении)
- [x] `validateOrdering` — prflx > srflx в runtime (R4)
- [x] Тесты с ручным расчётом для host/srflx/relay

## Чеклист для ИИ-ревью

```
[x] Используется int (64-bit safe для промежуточных вычислений)
[x] typePref prflx > srflx enforced в config
[x] Не дублировать формулу pair priority (§6.1.2.3) — разные функции
[x] RECOMMENDED defaults отдельно от MUST-валидации
```
