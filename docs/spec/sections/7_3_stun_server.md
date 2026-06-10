# RFC 8445 §7.3 / §7.3.1 — STUN Server Procedures (Full)

> **Статус**: `done`
> **Код**: `lib/src/connectivity/stun_server_handler.dart`
> **Тесты**: `test/spec/rfc_7_3_stun_server_test.dart`, `test/spec/rfc_7_3_1_2_relay_mapped_test.dart`
> **См. также**: `7_3_1_4_triggered_checks.md`, `7_2_5_1_role_conflict.md`

## Нормативные требования

### §7.3 Base

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §7.3 | Receive Binding on base of each exchanged candidate | MUST |
| R2 | §7.3 | Short-term credentials MUST (MESSAGE-INTEGRITY) | MUST |
| R3 | §7.3 | Valid username: `peerUfrag:localUfrag` (first part = local ufrag) | MUST |
| R4 | §7.3 | Request before remote candidates → MUST respond immediately (no peer password yet) | MUST |
| R5 | §7.3 | No ALTERNATE-SERVER; FINGERPRINT MUST | MUST |
| R13 | §7.3 | DSCP на Binding responses = data packets (если используется) | SHOULD |

### §7.3.1.2 Mapped Addresses

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R6 | §7.3.1.2 | Relayed: source from XOR-PEER-ADDRESS or ChannelData bind | MUST |

### §7.3.1.3 Remote Peer-Reflexive

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R7 | §7.3.1.3 | Unknown source → new remote prflx (type, priority from PRIORITY, foundation arbitrary) | MUST |
| R8 | §7.3.1.3 | componentId = local candidate's component | MUST |
| R9 | §7.3.1.3 | Do not pair prflx with local candidates | MUST |

### §7.3.1.5 Nominated Flag (Controlled)

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R10 | §7.3.1.5 | USE-CANDIDATE + accept → nominated on valid pair | MUST |
| R11 | §7.3.1.5 | Reject nomination → 400 error | MUST |
| R12 | §7.3.1.5 | Triggered check failure on nomination → Failed checklist | MUST |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Entry | `onBindingRequest(...)` | `stun_server_handler.dart` |
| Auth | `validateUsername(...)` | `stun_server_handler.dart` |
| Mapped | `computeMappedAddress(...)` | `stun_server_handler.dart` |
| Remote prflx | `learnRemotePrflx(...)` | `prflx_discovery.dart` |
| Nomination | `applyImmediateControlledNomination(...)` | `server_nomination_handler.dart` |
| Response send | `buildBindingResponseSendRequest` | `stun_binding_response_send.dart` |
| Triggered | → `7_3_1_4_triggered_checks.md` | |

## Implementation status

- [x] `IceAgent.handleIncomingBinding` — фасад над `handleIncomingBindingRequest`

- [x] `handleIncomingBindingRequest` entry point
- [x] `validateServerUsername` / `parseRemoteUsernameFragment`
- [x] Early success response без peer password (§7.3)
- [x] `buildBindingSuccessResponse` / `buildBindingErrorResponse`
- [x] `detectServerRoleConflict` → 487 (§7.3.1.1)
- [x] `learnRemotePeerReflexiveCandidate` (§7.3.1.3)
- [x] Triggered checks делегированы §7.3.1.4
- [x] Lite USE-CANDIDATE path (§7.3.2)
- [x] `verifyStunMessageIntegrity` / `verifyStunFingerprint` (§7.3)
- [x] `verifyIncomingBindingRequestAuth` — после answer с local password
- [x] Response MI подписывается `localCredentials.password` (§7.2.2)
- [x] `resolveRelayBindingPeerAddress` / `parseXorPeerAddressFromPacket` (§7.3.1.2)
- [x] `relayPeerAddress` / `turnWrapperPacket` в `IncomingBindingContext`
- [x] Controlled nomination reject 400 (§7.3.1.5)
- [x] `applyImmediateControlledNomination` — Succeeded pair + USE-CANDIDATE (§7.3.1.5)
- [x] `pendingControlledNomination` на triggered queue → `triggeredByUseCandidate` (§7.3.1.5)
- [x] DSCP на Binding response — `responseDscp`, `dscpForResponse`, `responseSend` (§7.3)

## Чеклист для ИИ-ревью

```
[x] Early response without peer password
[x] Full vs lite server paths split
[x] Role conflict → 7_2_5_1 server side
[x] After answer: run 7.3.1.3–7.3.1.4
[x] Full 7.3.1.5 nominated flag on valid list
```
