# RFC 8445 §16 — STUN Extensions (Wire Format)

> **Статус**: `done`
> **Код**: `lib/src/connectivity/stun_ice_attributes.dart`
> **Тесты**: `test/spec/rfc_16_stun_attributes_test.dart`
> **См. также**: `7_1_stun_extensions.md` (usage)

## Нормативные требования

### §16.1 Attributes

| ID | RFC | Атрибут | Type | Value |
|----|-----|---------|------|-------|
| R1 | §16.1 | PRIORITY | 0x0024 | uint32 BE |
| R2 | §16.1 | USE-CANDIDATE | 0x0025 | empty (flag) |
| R3 | §16.1 | ICE-CONTROLLED | 0x8029 | uint64 tiebreaker BE |
| R4 | §16.1 | ICE-CONTROLLING | 0x802A | uint64 tiebreaker BE |
| R5 | §16.1 | Same tiebreaker all Binding requests per session until 487 | MUST |
| R6 | §16.1 | MAY change tiebreaker on ICE restart | MAY |

### §16.2 Error Codes

| ID | RFC | Код | Значение |
|----|-----|-----|----------|
| R7 | §16.2 | 487 | Role Conflict |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Encode | `IceStunAttributeEncoder` | `stun_ice_attributes.dart` |
| Decode | `IceStunAttributeDecoder` | `stun_ice_attributes.dart` |
| Constants | `IceStunAttributeType` | `stun_ice_attributes.dart` |

## Implementation status

- [x] Encode PRIORITY, USE-CANDIDATE, ICE-CONTROLLING/CONTROLLED
- [x] Big-endian uint32/uint64
- [x] XOR-MAPPED-ADDRESS encode/decode (IPv4 + IPv6)
- [x] XOR-PEER-ADDRESS decode/encode (RFC 5766, §7.3.1.2)
- [x] `StunErrorCode.roleConflict` = 487
- [x] `buildBindingErrorResponse` / `parseStunBindingResponse` — 487 roundtrip (§16.2)
- [x] Decode ICE attrs из входящих STUN (`parseIceBindingAttributes`)

## Чеклист для ИИ-ревью

```
[x] Big-endian uint32/uint64
[x] USE-CANDIDATE length 0
[x] Tiebreaker stable per session (agent-level, `IceAgentState.tiebreaker`)
[x] 487 error code constant
```
