# RFC 8445 §7.3.2 — Lite STUN Server Procedures

> **Статус**: `done`
> **Код**: `lib/src/connectivity/lite_stun_server_handler.dart`
> **Тесты**: `test/spec/rfc_7_3_2_lite_server_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §7.3.2 | USE-CANDIDATE + accept → construct pair (local=recv addr, remote=source) | MUST |
| R2 | §7.3.2 | Arbitrary priority → valid list | MUST |
| R3 | §7.3.2 | nominated flag = true | MUST |
| R4 | §7.3.2 | Concludes ICE for component → §8 | MUST |
| R5 | §7.3 | Base STUN server rules (auth, fingerprint) still apply | MUST |

## Отличия от full server

- Нет triggered-check queue (§7.3.1.4) для lite.
- Номинация сразу на valid list без prior check.

## Implementation status

- [x] `lite_stun_server_handler.dart` — отдельный handler
- [x] `handleLiteUseCandidate` — pair local=recv, remote=source (R1)
- [x] Arbitrary priority на valid list (R2)
- [x] `nominated: true` через `onLiteFullNominationAccepted` (R3, R4)
- [x] Интеграция в `handleIncomingBindingRequest` (lite path)
- [x] `StunServerBindingOutcome.liteConclusion` для §8.2
- [x] MESSAGE-INTEGRITY verify через общий `handleIncomingBindingRequest` (R5)
- [x] `acceptNomination: false` → reject без valid list (§7.3.2)
- [x] `shouldHandleLiteUseCandidate` — gated lite path

## Чеклист для ИИ-ревью

```
[x] Отдельный handler, не copy-paste full
[x] Нет CheckScheduler / triggered queue для lite USE-CANDIDATE
[x] Pair → valid list напрямую
[x] Base STUN auth rules apply to lite (R5)
```
