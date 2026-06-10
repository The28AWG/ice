# RFC 8445 §5.1.1 — Gathering Candidates

> **Статус**: `done`
> **Код**: `lib/src/gathering/candidate_gatherer.dart`, `lib/src/gathering/host_gatherer.dart`, `lib/src/gathering/stun_turn_gatherer.dart`
> **Тесты**: `test/spec/rfc_5_1_1_gathering_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §5.1.1 | Типы: host, server-reflexive, peer-reflexive (позже), relayed | MUST |
| R2 | §5.1.1.1 | Host: bind UDP на каждый IP × component; base = candidate | MUST |
| R3 | §5.1.1.1 | Loopback MUST NOT включаться в candidates | MUST |
| R4 | §5.1.1.1 | Отдельный RTCP candidate, если нет уверенности в RTP/RTCP mux | MUST |
| R5 | §5.1.1.1 | Component ID начинается с 1, +1 для каждого component | SHOULD |
| R6 | §5.1.1.2 | SHOULD gather srflx/relayed; Ta пейсит STUN/TURN транзакции | SHOULD/MUST |
| R7 | §5.1.1.2 | Agents MUST support backwards-compat Binding mode [RFC5389] | MUST |
| R8 | §5.1.1.2 | Relayed ≡ host → relayed MUST быть отброшен | MUST |
| R9 | §5.1.1.3 | Foundation по type, base IP, STUN/TURN server IP, transport | MUST |
| R10 | §5.1.1.4 | Srflx/relayed MUST keep alive до завершения ICE (§8.3) | MUST |
| R11 | §5.1.1.2 | Не чаще 1 транзакции на Ta expiration | SHOULD |

## Процедура (шаги RFC)

1. Для каждого component — host candidates (§5.1.1.1).
2. Паринг host × STUN/TURN servers; Binding/Allocate по Ta (§5.1.1.2).
3. Вычислить foundation (§5.1.1.3).
4. Запустить keepalive для srflx/relayed (§5.1.1.4).

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Host gather | `gatherHostCandidates(...)` | `host_gatherer.dart` |
| STUN/TURN | `gatherServerCandidates(...)` | `stun_turn_gatherer.dart` |
| Foundation | `computeFoundation(...)` | `foundation.dart` |
| Ta pacing | `GatherScheduler` | `gather_scheduler.dart` |
| Оркестрация | `CandidateGatherer.gather()` | `candidate_gatherer.dart` |
| Gathering Binding | `buildGatherStunBindingRequest`, `parseGatherBindingMappedAddress` | `stun_gathering_binding.dart` |

## Граничные случаи

- IPv6 link-local + privacy addresses (§5.1.1.1 exceptions).
- Allocate rejected → fallback Binding для srflx.
- NAT64: IPv4 srflx от IPv6-only agent.
- Peer-reflexive не собирается здесь.

## Примеры RFC §15

- §15.1 шаги (1)–(4): STUN allocate L и R.

## Implementation status

- [x] Host gathering с фильтрацией loopback (`host_gatherer.dart`)
- [x] STUN/TURN через `GatherTransport` delegate (`gather_transport.dart`)
- [x] Foundation computation (`foundation_assigner.dart`)
- [x] Ta pacing (`gather_scheduler.dart`, `runGatherWorkPaced`)
- [x] TURN fallback → Binding при resource exhausted (R8)
- [x] Relayed ≡ host discard (`isRelayedIdenticalToHost`)
- [x] Keepalive hooks (`gather_keepalive.dart`)
- [x] Оркестрация (`candidate_gatherer.dart`)
- [x] Unauthenticated RFC 5389 Binding + legacy MAPPED parse (R7)
- [x] ALTERNATE-SERVER ignored при parse mapped (§5.1.1.2)
- [ ] Реальный UDP bind / interface discovery — вне scope (`GatherTransport`)
- [x] IPv6 link-local / privacy address exceptions (`host_address_filter.dart`, `HostGatherFilterPolicy`)
- [ ] DNS SRV discovery STUN/TURN — вне scope библиотеки

## Чеклист для ИИ-ревью

```
[x] Lite gathering (§5.2) — отдельный модуль
[x] Нет connectivity checks в gathering
[x] Transport abstracted (GatherTransport, не raw Socket)
[x] R6–R8 покрыты тестами с fake STUN/TURN
[x] Deprecated IPv6 / IPv4-mapped / privacy+link-local rules (§5.1.1.1)
```
