# RFC 8445 §6.1.2.2 / §6.1.2.4 / §6.1.2.5 — Forming Candidate Pairs

> **Статус**: `done`
> **Код**: `lib/src/checklist/checklist_builder.dart`
> **Тесты**: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.1.2.2 | Пары: local × remote, same component, same data stream, same IP family | MUST |
| R2 | §6.1.2.2 | IPv6 link-local MUST NOT pair с non-link-local | MUST |
| R3 | §6.1.2.2 | Default pair = оба default candidates для component | MUST |
| R4 | §6.1.2.4 | Local reflexive → заменить local на base перед prune | MUST |
| R5 | §6.1.2.4 | Prune redundant: same local base + same remote address | MUST |
| R6 | §6.1.2.5 | MUST limit total pairs в checklist set (default 100, configurable) | MUST |
| R7 | §6.1.2.5 | Discard lower-priority pairs evenly across checklists | SHOULD |
| R8 | §6.1.2.1 | Checklist initial state: Running | MUST |

## Процедура (полный pipeline)

1. `formCandidatePairs(local, remote)` → §6.1.2.2
2. `computePairPriority` + sort → §6.1.2.3 (отдельный spec)
3. `replaceReflexiveWithBase` → §6.1.2.4
4. `pruneRedundantPairs` → §6.1.2.4
5. `enforcePairLimit` → §6.1.2.5
6. `initializePairStates` → §6.1.2.6 (отдельный spec)

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Pairing | `formCandidatePairs(...)` | `checklist_builder.dart` |
| Reflexive→base | `replaceReflexiveWithBase(...)` | `checklist_builder.dart` |
| Prune | `pruneRedundantPairs(...)` | `checklist_builder.dart` |
| Limit | `enforcePairLimit(..., maxPairs: 100)` | `checklist_builder.dart` |
| Build | `buildChecklist(...)` | `checklist_builder.dart` |

## Граничные случаи

- RTP/RTCP mux: разное число components у агентов.
- Только IPv4 / только IPv6 / dual-stack pairing.
- Новый prflx → rebuild checklist (§6.1.2 intro).

## Implementation status

- [x] `formCandidatePairs` с IP family filter
- [x] Link-local pairing rule
- [x] Prune + limit
- [x] `ChecklistConfig.maxPairs` (default 100)
- [x] Integration с pair priority и pair states

## Чеклист для ИИ-ревью

```
[x] formCandidatePairs — pure function, без side effects
[x] Prune после sort by priority
[x] Limit применяется к checklist set, не per-checklist only
[x] Default pair помечается флагом
[x] enforcePairLimit удаляет глобально lowest-priority пары (R7 spread)
```
