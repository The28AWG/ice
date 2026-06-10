# RFC 8445 §7.1 — STUN Extensions

> **Статус**: `done`
> **Код**: `lib/src/connectivity/stun_ice_attributes.dart`
> **Тесты**: `test/spec/rfc_7_1_stun_extensions_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §7.1 | Атрибуты только для ICE connectivity checks | MUST |
| R2 | §7.1.1 | PRIORITY MUST в Binding request; typePref как prflx (§5.1.2) | MUST |
| R3 | §7.1.2 | Controlling MUST USE-CANDIDATE при nomination (§8.1.1) | MUST |
| R4 | §7.1.2 | Controlled MUST NOT USE-CANDIDATE | MUST |
| R5 | §7.1.3 | Controlling MUST ICE-CONTROLLING в request | MUST |
| R6 | §7.1.3 | Controlled MUST ICE-CONTROLLED в request | MUST |
| R7 | §7.1.3 | Tiebreaker value в ICE-CONTROLLING/CONTROLLED | MUST |
| R8 | §7.2.4 | FINGERPRINT MUST; no RFC 3489 compat для checks | MUST |
| R9 | §7.2.2 | Short-term credentials; username = `remoteUfrag:localUfrag` | MUST |

## STUN атрибуты (§16.1)

| Атрибут | Код | Направление |
|---------|-----|-------------|
| PRIORITY | 0x0024 | request |
| USE-CANDIDATE | 0x0025 | request (controlling only) |
| ICE-CONTROLLED | 0x8029 | request (controlled) |
| ICE-CONTROLLING | 0x802A | request (controlling) |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Build request attrs | `buildIceAttributes(role, priority, nominate)` | `stun_ice_attributes.dart` |
| Encode/decode | `IceStunExtensions` | `stun_ice_attributes.dart` |
| Credentials | `formCheckCredentials(...)` | `stun_credentials.dart` |

## Граничные случаи

- USE-CANDIDATE только при повторной nomination check.
- При role switch — другой атрибут controlling/controlled.
- PRIORITY для prflx local candidate в request.

## Implementation status

- [x] Encode всех 4 атрибутов (`buildIceStunAttributes`)
- [x] `buildIceAttributes` по роли
- [x] `formCheckUsername` R9
- [x] Тесты encode + Binding request integration
- [x] Decode ICE attrs (`parseIceBindingAttributes`, `isValidIceBindingAttributes`)
- [x] `verifyOutgoingBindingResponseAuth` — §7.2.2 response MI + FINGERPRINT

## Чеклист для ИИ-ревью

```
[x] Не смешивать с generic STUN client (делегат)
[x] Controlled никогда не ставит USE-CANDIDATE
[x] Username order: peer:local
[x] FINGERPRINT required flag в builder
```
