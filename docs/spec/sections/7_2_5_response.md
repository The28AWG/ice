# RFC 8445 §7.2.5 — Processing the Response

> **Статус**: `done`
> **Код**: `lib/src/connectivity/response_handler.dart`
> **Тесты**: `test/spec/rfc_7_2_5_response_test.dart`
> **См. также**: `7_2_5_1_role_conflict.md` (487)

## Нормативные требования

### Общее

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §7.2.5 | Correlate response по transaction ID → candidate pair | MUST |

### Failure (§7.2.5.2)

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R2 | §7.2.5.2.1 | Non-symmetric addresses → pair Failed | MUST |
| R3 | §7.2.5.2.3 | Transaction timeout → pair Failed | MUST |
| R4 | §7.2.5.2.4 | Unrecoverable STUN error → SHOULD Failed | SHOULD |
| R5 | §7.2.5.2.2 | Hard ICMP → SHOULD Failed (if supported) | SHOULD |
| R6 | §7.2.5.2 | Failed на одной паре — не менять другие с тем же foundation | MUST |

### Success (§7.2.5.3)

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R7 | §7.2.5.3 | Success ⟺ success response + symmetric addresses | MUST |
| R8 | §7.2.5.3.1 | Unknown mapped → new local prflx candidate | MUST |
| R9 | §7.2.5.3.2 | Construct valid pair; add to valid list (3 cases) | MUST |
| R10 | §7.2.5.3.3 | Check pair + valid pair → Succeeded; unfreeze same foundation | MUST |
| R11 | §7.2.5.3.4 | USE-CANDIDATE success → nominated=true; failure → valid list remove, Failed, checklist Failed | MUST |
| R12 | §7.2.5.4 | Update checklist Failed/Succeeded per valid list | MUST |

## Маппинг на код

| Ветка | Метод | Файл |
|-------|-------|------|
| Entry | `handleBindingResponse(...)` | `response_handler.dart` |
| Correlation | `correlateBindingResponse(...)` | `pending_check_correlation.dart` |
| ICMP | `handleBindingIcmpFailure(...)` | `response_handler.dart` + `icmp_failure.dart` |
| Symmetry | `isSymmetric(...)` | `address_symmetry.dart` |
| Role conflict | `handleRoleConflictResponse(...)` | `role_conflict.dart` |
| Failure | `handleCheckFailure(...)` | `response_handler.dart` |
| Prflx local | `discoverLocalPrflx(...)` | `prflx_discovery.dart` |
| Valid pair | `constructValidPair(...)` | `valid_pair.dart` |
| Valid list | `addToValidList(...)` | `valid_list.dart` |
| Nomination | `updateNominatedFlag(...)` | `nomination_handler.dart` |
| Checklist | `updateChecklistState(...)` | `checklist_state.dart` |

## Граничные случаи

- Valid pair не в checklist (NAT, reflexive) — case 3 §7.2.5.3.2.
- Nomination failure на controlled (triggered USE-CANDIDATE).
- Multiple valid lists (one per checklist).

## Примеры RFC §15

- §15.1: symmetric response MA=$NAT-PUB-1.

## Implementation status

- [x] `IceAgent.applyBindingResponse` / `applyBindingTimeout`
- [x] `handleBindingResponse` dispatch
- [x] Symmetry check (`address_symmetry.dart`)
- [x] Timeout / non-symmetric / STUN error → Failed
- [x] Success pipeline: prflx, valid pair, valid list, Succeeded
- [x] Role conflict делегирован §7.2.5.1
- [x] `verifyOutgoingBindingResponseAuth` — MI + FINGERPRINT на response (§7.2.2)
- [x] `handleBindingResponse` — invalid auth → Failed (§7.2.5.2.4)
- [x] `handleBindingIcmpFailure` — hard ICMP Type 3 codes 2–4 (§7.2.5.2.2)
- [x] `correlateBindingResponse` / transaction ID verify (§7.2.5 R1)
- [x] Nomination failure → checklist Failed (§7.2.5.3.4, §7.3.1.5)

## Чеклист для ИИ-ревью

```
[x] Transaction ID correlation
[x] Valid list отделён от checklist
[x] nominated flag only on valid list pairs
[x] Foundation unfreeze — весь checklist set
[x] Не дублировать role conflict logic (487 → `handleRoleConflictResponse`)
```
