# RFC 8445 §7.2 — STUN Client Procedures

> **Статус**: `done`
> **Код**: `lib/src/connectivity/connectivity_checker.dart`, `lib/src/connectivity/stun_binding_request.dart`
> **Тесты**: `test/spec/rfc_7_2_stun_client_test.dart`
> **См. также**: `7_1_stun_extensions.md`, `7_2_5_response.md`

## Нормативные требования

### §7.2.1 TURN Permissions

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §7.2.1 | Relayed local → CreatePermission to remote IP if not exists | MUST |
| R2 | §7.2.1 | Keep permission until ICE concludes | MUST |
| R3 | §7.2.1 | RECOMMENDED defer TURN channel until ICE complete | SHOULD |

### §7.2.4 Sending the Request

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R4 | §7.2.4 | Binding from local base to remote candidate | MUST |
| R5 | §7.2.4 | FINGERPRINT MUST; no RFC 3489 compat | MUST |
| R6 | §7.2.4 | RFC 5389 construction | MUST |

### §7.2.3 Diffserv

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R7 | §7.2.3 | SHOULD same DSCP as data packets | SHOULD |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Send check | `ConnectivityChecker.sendConnectivityCheck` | `connectivity_checker.dart` |
| Build request | `buildConnectivityBindingRequest` | `stun_binding_request.dart` |
| DSCP select | `selectConnectivityCheckDscp` | `dscp_selection.dart` |
| Outbound ctx | `StunSendRequest` | `stun_send_request.dart` |

## Implementation status

- [x] `ConnectivityChecker.sendConnectivityCheck` — send from base
- [x] TURN `createTurnPermission` callback для relayed
- [x] FINGERPRINT + MESSAGE-INTEGRITY в `buildConnectivityBindingRequest`
- [x] §7.2.3 Diffserv — `dscpForCheck`, `StunSendRequest.dscp`, `selectConnectivityCheckDscp`
- [x] §7.3 DSCP на responses — см. `7_3_stun_server.md` (`responseSend`)
- [x] Response MI verify — `verifyOutgoingBindingResponseAuth` (§7.2.2)

## Чеклист для ИИ-ревью

```
[x] Send from base, not reflexive address
[x] Permission before relayed check
[x] FINGERPRINT always on
[x] Credentials из 7_1
```
