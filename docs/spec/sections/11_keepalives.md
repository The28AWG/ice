# RFC 8445 §11 — Keepalives

> **Статус**: `done`
> **Код**: `lib/src/keepalive/keepalive_manager.dart`
> **Тесты**: `test/spec/rfc_11_keepalives_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §11 | MUST send keepalives for each data session | MUST |
| R2 | §11 | Full ICE + ICE peer → STUN keepalives MUST | MUST |
| R3 | §11 | Send keepalive if no packet on pair in last Tr seconds | MUST |
| R4 | §11 | Tr SHOULD 15s; MAY bigger; MUST NOT < 15s | MUST/SHOULD |
| R5 | §11 | After selected pairs — keepalive only on selected pairs | MUST |
| R6 | §11 | Stop keepalives when stream removed or ICE terminated | MUST |
| R7 | §11 | STUN Binding **Indication**; no auth; FINGERPRINT SHOULD | MUST/SHOULD |
| R8 | §11 | Indication: no other attributes; same local/remote as data | MUST |
| R9 | §11 | MUST still respond to connectivity checks on keepalive path | MUST |
| R10 | §5.1.1.4 | Srflx bindings / TURN Refresh until ICE complete (§8.3) | MUST |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Timer | `KeepaliveManager` | `keepalive_manager.dart` |
| Send | `sendStunKeepalive(pair)` | `stun_keepalive.dart` |
| Track last packet | `onDataSent(pair)` | `keepalive_manager.dart` |
| Selected pairs only | `updateSelectedPairs(...)` | `keepalive_manager.dart` |
| Gathering keepalive | `CandidateKeepalive` | `candidate_keepalive.dart` |
| TURN Refresh wire | `buildTurnRefreshRequest` | `turn_refresh.dart` |
| Srflx binding refresh | `buildGatherBindingRefreshRequest` | `gather_binding_refresh.dart` |
| Refresh tick + paths | `runCandidateBindingRefreshTick` | `keepalive_tick.dart` |

## Граничные случаи

- Tr configurable but ≥ 15s default enforcement.
- Multiple components — keepalive per selected pair.
- Binding Indication vs Binding Request response path.
- ICE not yet Completed — keepalive на valid pairs? (§11: selected only after produced).

## Implementation status

- [x] `KeepaliveManager` с injectable `DateTime now`
- [x] `KeepaliveConfig` — Tr default 15s, min 15s
- [x] `buildBindingIndication` — no auth, FINGERPRINT only
- [x] Start/stop lifecycle, selected pairs filter
- [x] `shouldMaintainCandidateBinding` для srflx/relay (§5.1.1.4)
- [x] `runKeepaliveTick` / `tickAgentKeepalives` — periodic tick без Timer (§11)
- [x] `IceAgent.tickKeepalives` — интеграция с agent
- [x] `tickCandidateBindingRefreshes` — srflx/relay binding refresh (§5.1.1.4)
- [x] `buildTurnRefreshRequest` — TURN Refresh wire (RFC 5766 §7, §11 R10)
- [x] `buildGatherBindingRefreshRequest` — srflx Binding refresh (§5.1.1.4)
- [x] `runCandidateBindingRefreshTick` — wire paths для due targets

## Чеклист для ИИ-ревью

```
[x] Indication, не Request
[x] No MESSAGE-INTEGRITY on indication
[x] Tr >= 15 enforced
[x] Stop on ICE Failed/terminated
[x] Отделено от connectivity check scheduler
```
