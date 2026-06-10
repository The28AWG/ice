# RFC 8445 §12 — Data Handling

> **Статус**: `done`
> **Код**: `lib/src/transport/data_sender.dart`, `lib/src/transport/data_receiver.dart`, `lib/src/transport/turn_data_transport.dart`
> **Тесты**: `test/spec/rfc_12_data_handling_test.dart`

## Нормативные требования

### §12.1 Sending

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §12.1 | MAY send on any valid pair before selected pairs | MAY |
| R2 | §12.1 | After selected pairs — MUST send only on selected pairs | MUST |
| R3 | §12.1 | Send from local base to remote candidate | MUST |
| R4 | §12.1 | Relayed → via TURN base [RFC5766] | MUST |
| R5 | §12.1 | Selected pair empty if Running + no prior selected (post-restart) | MUST |
| R6 | §12.1 | Running + prior selected from restart → keep previous | MUST |
| R7 | §12.1 | No selected for all components → MUST NOT send data for stream | MUST |
| R8 | §12.1.1 | Lite MUST NOT send until valid list has pair per component | MUST |

### §12.2 Receiving

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R9 | §12.2 | SHOULD receive on any candidate from last exchange | SHOULD |
| R10 | §12.2 | RTP new source → jitter buffer readjust RECOMMENDED | RECOMMENDED |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Resolve path | `resolveSendPath(stream, component)` | `data_sender.dart` |
| Lite resolve | `resolveLiteDataSendPath` | `lite_agent_data.dart` |
| TURN mode | `planTurnDataTransport`, `shouldDeferTurnChannelBind` | `turn_data_transport.dart` |
| Send | `sendData(bytes, selectedPair)` | `data_sender.dart` |
| Receive filter | `onIncomingDatagram(...)` | `data_receiver.dart` |

## Implementation status

- [x] `IceAgent.resolveDataSendPath` — фасад над `resolveSendPath`
- [x] `resolveLiteDataSendPath` — lite session facade (§12.1.1 R8)
- [x] `resolveSendPath` — base → remote (R3, R4)
- [x] `canSendForStream` — full MAY on valid / MUST selected (R1–R2)
- [x] Lite guard: valid pair per component (R8)
- [x] `resolveSelectedPairForComponent` — restart previous selected (R5–R6)
- [x] `shouldAcceptIncomingDatagram` (R9)
- [x] `planTurnDataTransport` — permission during ICE, channel after complete (§7.2.1 RECOMMENDED)
- [x] `DataSendPath.turnTransportMode` — hint для TURN stack
- [ ] RTP jitter buffer (R10) — вне scope

## Чеклист для ИИ-ревью

```
[x] Selected pair guard после nomination
[x] Lite stricter than full (R8)
[x] TURN channel creation RECOMMENDED post-ICE
[x] Transport layer only — no RTP parsing required
```
