# RFC 8445 §6.2 — Lite Implementation Procedures (Processing)

> **Статус**: `done`
> **Код**: `lib/src/agent/lite_ice_agent.dart`, `lib/src/agent/peer_ice_verify.dart`
> **Тесты**: `test/spec/rfc_6_2_lite_processing_test.dart`, `test/spec/rfc_15_examples_lite_full_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.2 | Skip most §6 steps except peer ICE verify + role | MUST |
| R2 | §6.2 | Lite controlling (peer also lite): pick pair from exchange | MUST |
| R3 | §6.1.1 | Lite+full: lite controlled; ICE state Running | MUST |
| R4 | §6.2 | IPv4-only lite controlling: one pair per component | MUST |
| R5 | §6.2 | No checklist state machines, no outbound checks | MUST |

## Маппинг на code

| Сценарий | Класс | Файл |
|----------|-------|------|
| Lite agent | `LiteIceAgent` | `lite_ice_agent.dart` |
| Session bootstrap | `LiteAgentSession`, `createLiteAgentFromLocalExchange` | `lite_agent_bootstrap.dart` |
| Peer exchange | `beginLitePeerExchange` | `lite_agent_bootstrap.dart` |
| Incoming nomination | `handleLiteIncomingBinding` | `lite_agent_bootstrap.dart` |
| Data path | `resolveLiteDataSendPath` | `lite_agent_data.dart` |
| Peer ICE verify | `verifyPeerIceSupport`, `requirePeerIceSupport` | `peer_ice_verify.dart` |
| Role only | uses `determineInitialRole` | `role_determination.dart` |
| Server checks | `StunServerHandler` | `stun_server_handler.dart` |

## Implementation status

- [x] `LiteIceAgent` — отдельный класс (`lite_ice_agent.dart`)
- [x] Роль через `determineInitialRole`
- [x] Lite+lite controlling → `concludeLiteToLiteIfReady`
- [x] `skipsOutboundChecks` — нет outbound checks
- [x] `verifyPeerIceSupport` / `createStateFromPeerExchange` — peer ICE verify hook (R1)
- [x] `PeerIceUnsupportedException` при невалидном peer exchange
- [x] `LiteAgentSession` — оркестрация gather → exchange → conclusion
- [x] `handleLiteIncomingBinding` — lite+full USE-CANDIDATE (§7.3.2, §8.2)
- [x] `resolveLiteDataSendPath` — §12.1.1 после valid list

## Чеклист для ИИ-ревью

```
[x] LiteIceAgent не extends FullIceAgent
[x] Нет CheckScheduler для lite
[x] State always Running until §8.2 concludes
```
