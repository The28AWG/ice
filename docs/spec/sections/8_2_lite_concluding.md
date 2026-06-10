# RFC 8445 §8.2 — Lite Concluding ICE

> **Статус**: `done`
> **Код**: `lib/src/nomination/lite_ice_conclusion.dart`, `lib/src/gathering/rfc6724_address_selection.dart`
> **Тесты**: `test/spec/rfc_8_2_lite_concluding_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §8.2 | Lite + full peer: accept nomination → nominated → selected | MUST |
| R2 | §8.2 | All components nominated → ICE Completed | MUST |
| R3 | §8.2 | Lite + lite: pair same stream/component/transport/IP family | MUST |
| R4 | §8.2 | One pair per component → valid list; multiple → RFC 6724 pick | RECOMMENDED |
| R5 | §8.2 | All single pairs → Completed; else controlling sends updated candidate list | MUST |
| R6 | §8.2 | Free unused hosts → §8.3.2 | SHOULD |

## Сценарии

| Peer | Поведение |
|------|-----------|
| Full | Ждать USE-CANDIDATE от controlling |
| Lite | Local pairing + optional re-exchange |

## Implementation status

- [x] `concludeLiteToLite` — pairing без connectivity checks (R3)
- [x] Single pair → Completed; multiple → `needsCandidateReexchange` (R5)
- [x] `pickLitePairByRfc6724` / `compareRfc6724Addresses` — RFC 6724 §2.1 (R4)
- [x] `onLiteFullNominationAccepted` — lite + full peer (R1, R2)
- [x] `isLiteFullSessionComplete`
- [x] RFC 6724 default address selection (precedence + label, tie → pair priority)
- [x] Интеграция с `stun_server_handler` → `lite_stun_server_handler`

## Чеклист для ИИ-ревью

```
[x] Lite+lite без connectivity checks
[x] Re-exchange только если multiple pairs per component
[x] Не вызывать Full nomination controller
```
