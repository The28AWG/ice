# RFC 8445 §5.3 — Exchanging Candidate Information

> **Статус**: `done`
> **Код**: `lib/src/types/ice_credentials.dart`, `lib/src/types/candidate_description.dart`
> **Тесты**: `test/spec/rfc_5_3_candidate_exchange_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §5.3 | Exchange: candidates, lite/full flag, optional Ta, ufrag, password, options | MUST |
| R2 | §5.3 | Per candidate: address, transport, foundation, componentId, priority, type, related | MUST |
| R3 | §5.3 | Password: ≥128 bits RNG; ufrag: ≥24 bits RNG | MUST |
| R4 | §5.3 | Foundation ≤32 characters | MUST |
| R5 | §5.3 | After send — MUST receive STUN and data on each candidate | MUST |
| R6 | §5.3 | ICE usage defines encoding (SDP etc.) — вне пакета | N/A |

## Типы пакета (не signaling)

```dart
final class IceCredentials { String ufrag; String password; }
final class CandidateDescription { /* поля §5.3 */ }
final class IceParameters {
  List<CandidateDescription> candidates;
  IceImplementation implementation;
  Duration? pacingTa;
  IceCredentials credentials;
  Set<String> options; // 'ice2'
}
```

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Generate creds | `generateIceCredentials()` | `ice_credentials.dart` |
| Validate | `IceParameters.validate()` | `ice_parameters.dart` |
| Receive readiness | `requiredReceiveEndpoints`, `isReceiveReadyAfterExchange` | `candidate_receive_readiness.dart` |
| Exchange prepare | `prepareLocalIceParametersForExchange` | `ice_exchange_prepare.dart` |

## Граничные случаи

- Related address omitted для privacy.
- Ta omitted → default §14.2.
- Forking: multiple remote credential sets.

## Implementation status

- [x] `IceCredentials`, `IceParameters`
- [x] `IceCredentials.generate`, `validate`
- [x] Тесты для MUST R1–R4
- [x] `prepareLocalIceParametersForExchange` — gather → §5.1.3 prune → `IceParameters`
- [x] `requiredReceiveEndpoints` / `isReceiveReadyAfterExchange` — hook для transport (R5)
- [x] `shouldAcceptIncomingDatagram` — приём data на exchanged candidates (§12.2)

## Чеклист для ИИ-ревью

```
[x] Пакет не парсит SDP — только типы + validation
[x] RNG через injectable Random/Crypto
[x] ufrag/password non-empty validation
```
