# RFC 8445 §4 — Terminology

> **Статус**: `done`
> **Код**: `lib/src/types/`
> **Тесты**: `test/spec/rfc_4_terminology_test.dart`, `test/unit/rfc_4_terminology_types_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §4 | Термины RFC — единый словарь типов пакета | MUST |
| R2 | §4 | `Candidate` включает type, priority, foundation, base, component ID | MUST |
| R3 | §4 | `CandidatePair` = local + remote candidate | MUST |
| R4 | §4 | `Checklist` — упорядоченное множество пар; `Checklist Set` — упорядоченный список чеклистов | MUST |
| R5 | §4 | `Valid Pair` / `Valid List` — отдельные понятия от checklist | MUST |
| R6 | §4 | Роли: Controlling / Controlled; Nominated flag; Selected pair | MUST |
| R7 | §4 | Full vs Lite implementation — разные профили поведения | MUST |
| R8 | §4 | Ta — таймер новых STUN/TURN транзакций; RTO — retransmission timeout | MUST |

## Типы для реализации

| Термин RFC | Dart-тип | Файл |
|------------|----------|------|
| Transport Address | `TransportAddress` (IP + port + protocol) | `transport_address.dart` |
| Candidate type | `CandidateType` enum: host, srflx, prflx, relay | `candidate_type.dart` |
| Candidate | `Candidate` | `candidate.dart` |
| Candidate Pair | `CandidatePair` | `candidate_pair.dart` |
| Pair state | `PairState` | `pair_state.dart` |
| Checklist state | `ChecklistState` | `checklist_state.dart` |
| ICE session state | `IceSessionState` | `ice_session_state.dart` |
| Agent role | `IceRole` enum: controlling, controlled | `ice_role.dart` |
| Implementation mode | `IceImplementation` enum: full, lite | `ice_implementation.dart` |
| Foundation | `Foundation` (String ≤32 chars) | `foundation.dart` |

## Граничные случаи

- Component ID: 1..256; RTP=1, RTCP=2 (если не mux).
- Peer-reflexive кандидаты появляются в §7, не при gathering.
- Selected pair существует только после nomination всех компонентов.

## Implementation status

- [x] Все типы из таблицы определены
- [x] Имена полей совпадают с терминологией RFC
- [x] `sealed`/`enum` для состояний
- [x] Unit-тесты сериализации/равенства value types
- [x] Spec-compliance: Checklist ≠ ValidList, Foundation type, public API

## Чеклист для ИИ-ревью

```
[x] Нет синонимов (checklist ≠ valid list)
[x] CandidatePair не смешивает checklist-state и valid-list
[x] Foundation — отдельный тип, не raw String везде
[x] Публичный API экспортирует только нужные типы
```
