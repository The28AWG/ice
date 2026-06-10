# RFC 8445 §5.1.3 — Eliminating Redundant Candidates

> **Статус**: `done`
> **Код**: `lib/src/gathering/redundant_candidates.dart`
> **Тесты**: `test/spec/rfc_5_1_3_redundant_test.dart`, `test/spec/rfc_5_1_1_gathering_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §5.1.3 | Redundant ⟺ одинаковые transport address **и** base | MUST |
| R2 | §5.1.3 | Одинаковый transport address, разный base — **не** redundant | MUST |
| R3 | §5.1.3 | При redundant — SHOULD удалить кандидата с **меньшим** priority | SHOULD |

## Процедура

1. Для каждой пары кандидатов сравнить `(address, base)`.
2. Если оба совпадают — оставить higher priority.
3. Вернуть отфильтрованный список.

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Сравнение | `_isRedundant(a, b)` | `redundant_candidates.dart` |
| Фильтрация | `eliminateRedundantCandidates(List<Candidate>)` | `redundant_candidates.dart` |
| Exchange | `prepareLocalIceParametersForExchange` | `ice_exchange_prepare.dart` |

## Граничные случаи

- srflx + host без NAT: типичный redundant case.
- Несколько redundant в одной группе — оставить max priority.
- Порядок входного списка не должен влиять на результат.

## Implementation status

- [x] `eliminateRedundantCandidates`
- [x] Тест: srflx/host redundant
- [x] Тест: same address, different base — оба остаются
- [x] Тест: три кандидата, один winner
- [x] Тест: stable output при разном порядке входа
- [x] Тест: входной список не мутируется
- [x] Тест: разный transport protocol — не redundant
- [x] Integration: `gatherCandidates` без NAT → один host (§5.1.1 pipeline)

## Чеклист для ИИ-ревью

```
[x] Сравнение base, не только address
[x] Stable/deterministic output
[x] Не мутирует входной список
```
