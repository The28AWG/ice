# RFC 8445 §5.2 — Lite Implementation Procedures (Gathering)

> **Статус**: `done`
> **Код**: `lib/src/gathering/lite_gatherer.dart`
> **Тесты**: `test/spec/rfc_5_2_lite_gathering_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §5.2 | Только host candidates | MUST |
| R2 | §5.2 | Per IP family: zero or one candidate | MUST |
| R3 | §5.2 | Foundation разный для разных IP; иначе одинаковый | MUST |
| R4 | §5.2 | Уникальный priority per data stream | MUST |
| R5 | §5.2 | typePref SHOULD 126 при формуле §5.1.2.1 | SHOULD |
| R6 | §5.2 | IPv4 only: localPref SHOULD 65535 | SHOULD |
| R7 | §5.2 | IPv6/dual: localPref SHOULD по RFC 6724 | SHOULD |
| R8 | §5.2 | Default candidate per component | MUST |
| R9 | §5.2 | RTCP без mux → MUST candidate для RTCP | MUST |

## Маппинг на код

| Шаг | Метод | Файл |
|-----|-------|------|
| Gather | `gatherLiteCandidates(...)` | `lite_gatherer.dart` |
| Foundation | `assignLiteFoundations(...)` | `lite_gatherer.dart` |
| Default | `selectLiteDefaultCandidate(...)` | `lite_gatherer.dart` |
| RFC 6724 localPref | `computeRfc6724LocalPreference(...)` | `rfc6724_local_pref.dart` |
| Host discovery | `LiteHostDiscovery`, `gatherLiteCandidatesWithDiscovery` | `lite_host_discovery.dart` |
| Exchange prepare | `prepareLiteIceParametersForExchange` | `ice_exchange_prepare.dart` |

## Отличия от full (§5.1)

- Нет STUN/TURN gathering.
- Не более одного candidate на IP family.
- Нет connectivity checks (§6.2).

## Implementation status

- [x] Host-only gathering (`gatherLiteCandidates`)
- [x] One candidate per IP family
- [x] Foundation per IP
- [x] Default candidate selection
- [x] Loopback filter (`host_address_filter.dart`)
- [x] `LiteHostDiscovery` delegate — адреса снаружи (bind/interface в usage layer)
- [x] `prepareLiteIceParametersForExchange` — gather → `IceParameters` (§5.3)
- [x] RFC 6724 localPref для IPv6-only / dual-stack (§5.2 R7)

## Чеклист для ИИ-ревью

```
[x] Отдельный модуль, не if (lite) в FullGatherer
[x] Не вызывает STUN/TURN
[x] Foundation: increment per IP
[x] IPv4-only localPref 65535; IPv6/dual — RFC 6724 precedence
```
