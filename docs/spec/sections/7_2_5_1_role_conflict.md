# RFC 8445 §7.2.5.1 — Role Conflict

> **Статус**: `done`
> **Код**: `lib/src/connectivity/role_conflict.dart`
> **Тесты**: `test/spec/rfc_7_2_5_1_role_conflict_test.dart`, `test/spec/rfc_7_3_stun_server_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §7.2.5.1 | При 487 Role Conflict — агент с **меньшим** tie-breaker становится controlling | MUST |
| R2 | §7.2.5.1 | Агент с **большим** tie-breaker — controlled | MUST |
| R3 | §7.2.5.1 | Tie-breaker перегенерировать и повторить check | MUST |
| R4 | §7.3.1.1 | Серверная сторона: 487 если оба ICE-CONTROLLING или оба ICE-CONTROLLED | MUST |

## Маппинг на код

| Сторона | Метод |
|---------|-------|
| Client (487 recv) | `handleRoleConflictResponse(...)` |
| Server (detect) | `detectRoleConflict(request)` |

## Граничные случаи

- Одновременный конфликт на обоих агентах.
- Повторный 487 после смены tie-breaker (защита от цикла).

## Implementation status

- [x] Client procedure: switch role, new tiebreaker, Waiting + triggered
- [x] `detectServerRoleConflict` server-side (§7.3.1.1)
- [x] `resortChecklistSetForRole` после role switch (§7.2.5.1)
- [x] `compareIceTiebreakers` — unsigned 64-bit
- [x] Тесты client-side и server-side role conflict (§7.3.1.1 matrix)
- [x] §16.2 — 487 wire format (`rfc_16_stun_attributes_test.dart`)

## Чеклист для ИИ-ревью

```
[x] Сравнение tie-breaker как unsigned 64-bit
[x] Роль меняется до retry, не после
[x] Новый tie-breaker криптографически случайный (§6.1.1)
```
