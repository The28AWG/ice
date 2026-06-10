# RFC 8445 §6.1.2.3 — Computing Pair Priority and Ordering Pairs

> **Статус**: `done`
> **Код**: `lib/src/checklist/pair_priority.dart`
> **Тесты**: `test/spec/rfc_6_1_2_3_pair_priority_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.1.2.3 | `pair priority = 2^32 * MIN(G,D) + 2 * MAX(G,D) + (G>D ? 1 : 0)` где G — priority controlling, D — controlled | MUST |
| R2 | §6.1.2.3 | Пары сортируются по убыванию pair priority | MUST |
| R3 | §5.1.2.1 | Candidate priority: `2^24 * typePref + 2^8 * localPref + (256 - compId)` | MUST |

## Формулы

```
G = priority контролирующего агента (controlling)
D = priority контролируемого агента (controlled)
MIN/MAX — по числовому значению priority кандидата
```

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Candidate priority | `computeCandidatePriority(...)` | `pair_priority.dart` |
| Pair priority | `computePairPriority(local, remote, controlling)` | `pair_priority.dart` |
| Сортировка | `orderPairsByPriority(List<CandidatePair>)` | `pair_priority.dart` |

## Граничные случаи

- Одинаковые приоритеты — стабильный порядок (документировать tie-break).
- `compId` = 1..256.
- Controlling vs controlled меняет G/D.

## Implementation status

- [x] `computePairPriority` / `computePairPriorityForRole`
- [x] `orderPairsByPriority`
- [x] Unit-тесты с ручным расчётом
- [x] Тест из §15 (`Example15_1Ipv4`, R1/R2 ordering)

## Чеклист для ИИ-ревью

```
[x] Формула R1 побитово/арифметически эквивалентна RFC
[x] typePref/localPref — конфигурируемые, не захардкожены неверно
[x] Сортировка descending
[x] Тесты с точными ожидаемыми int-значениями
```
