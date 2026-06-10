# RFC 8445 §15 — Examples

> **Статус**: `done`
> **Код**: `test/fixtures/rfc8445_examples.dart`
> **Тесты**: `test/spec/rfc_15_examples_ipv4_test.dart`, `test/spec/rfc_15_examples_ipv6_test.dart`, `test/spec/rfc_15_examples_lite_full_test.dart`

## Назначение

Spec-контекст для **интеграционных fixtures** и regression-тестов. Не дублирует логику других spec-файлов — проверяет сквозное поведение.

## Примеры в RFC

| Подраздел | Топология | Spec fixture |
|-----------|-----------|--------------|
| §15.1 | IPv4, NAT, STUN, full+full | `Example15_1Ipv4` |
| §15.2 | IPv6 | `Example15_2Ipv6` |
| §15.3 | Lite + full | `rfc_15_examples_lite_full_test.dart` (integration) |

## §15.1 IPv4 — ключевые сущности

| Entity | Address | Mnemonic |
|--------|---------|----------|
| Agent L | 10.0.1.1 | L-PRIV-1 |
| Agent R | 192.0.2.1 | R-PUB-1 |
| STUN | 192.0.2.2 | STUN-PUB-1 |
| NAT (public) | 192.0.2.3 | NAT-PUB-1 |

### Фазы для тестирования

| Phase | RFC steps | Проверяемые spec-разделы |
|-------|-----------|--------------------------|
| Gathering | (1)–(8) | §5.1.1, §5.1.2, §14 |
| First checks | (9)–(12) | §6.1.4, §7.2.4, §7.3.1.4 |
| Triggered/success | (10)–(14) | §7.2.5.3, §7.3.1.4 |
| Nomination | later steps | §8.1 |
| Conclusion | end | §8.1.2 |

### STUN аннотации в call flow

- `S=` source, `D=` destination, `MA=` mapped address
- `USE-CAND` = USE-CANDIDATE attribute present

## Fixtures (структура)

```dart
// test/fixtures/rfc8445_examples.dart — кандидаты и адреса
// test/fixtures/example_15_1_call_flow.dart — call flow trace + matcher
Example15_1CallFlow.gatheringFlow();    // steps 1–8
Example15_1CallFlow.connectivityFlow(); // steps 9–21
findFirstCallFlowMismatch(expected:, actual:);
```

## Нормативные требования для тестов

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §15.1 | После gathering L имеет host + srflx (NAT-PUB-1) | MUST match example |
| R2 | §15.1 | (9) check R→L dropped (NAT filtering) | MUST |
| R3 | §15.1 | (10) L→R check через NAT-PUB-1 | MUST |
| R4 | §15.1 | Valid pair с mapped reflexive | MUST |
| R5 | §15 | Тесты без реальной сети — simulated NAT/STUN | MUST (project) |

## Implementation status

- [x] `Example15_1Ipv4` fixtures (`test/fixtures/rfc8445_examples.dart`)
- [x] `Example15_1GatherTransport` — simulated STUN (messages 1–4, 6–7)
- [x] `isExample15_1CheckDropped` — address-dependent filter (step 9)
- [x] Gathering tests (R1)
- [x] Pairing L1/R1/R2 tests
- [x] Connectivity steps 9, 10–13 tests
- [x] Steps 14–17: R triggered check → valid list R2
- [x] Steps 18–21: L USE-CANDIDATE nomination → ICE Completed
- [x] `Example15_2Ipv6` fixtures (`test/fixtures/example_15_2_ipv6.dart`)
- [x] `rfc_15_examples_ipv6_test.dart` — steps 1–12
- [x] Trace log matcher для call flow steps (`example_15_1_call_flow.dart`)
- [x] Lite+full integration: exchange → USE-CANDIDATE → data path (`rfc_15_examples_lite_full_test.dart`)

## Чеклист для ИИ-ревью

```
[x] Адреса точно как в RFC §15.1
[x] Полный call flow §15.1 (steps 9–21)
[x] Fixtures reusable (не hardcode в production)
[x] IPv4 example перед IPv6
[x] §15.2 IPv6 example (steps 1–12)
[x] Call flow trace matcher (steps 1–21, Figure 8)
```

## Промпт для сверки

```
Запусти test/spec/rfc_15_examples_ipv4_test.dart.
Сверь каждый шаг с §15.1 call flow в @docs/rfc8445.txt.
Укажи первый расходящийся шаг.
```
