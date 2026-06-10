# RFC 8445 §6.1.1 — Determining Role

> **Статус**: `done`
> **Код**: `lib/src/agent/role_determination.dart`, `lib/src/agent/tiebreaker.dart`
> **Тесты**: `test/spec/rfc_6_1_1_role_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §6.1.1 | Full + Full: initiator MUST controlling, responder MUST controlled | MUST |
| R2 | §6.1.1 | Full + Lite: full MUST controlling, lite MUST controlled | MUST |
| R3 | §6.1.1 | Lite + Lite: initiator MUST controlling; connectivity checks не отправляются | MUST |
| R4 | §6.1.1 | Роли persist на lifetime сессии | MUST |
| R5 | §6.1.1 | Redetermine при restart только если: full→lite, или role conflict (§7.3.1.1) | MUST |
| R6 | §6.1.1 | Agent MUST accept peer redetermination (RFC 5245 compat) | MUST |
| R7 | §7.1.3 | Tiebreaker — 64-bit в ICE-CONTROLLING/CONTROLLED для role conflict | MUST |

## Маппинг на код

| Сценарий | Метод | Файл |
|----------|-------|------|
| Начальная роль | `determineInitialRole(...)` | `role_determination.dart` |
| Tiebreaker | `generateTiebreaker()` | `tiebreaker.dart` |
| Restart roles | `mayRedetermineRoleOnRestart(...)` | `role_determination.dart` |
| Peer redetermination | `resolveRoleOnRestart(..., peerRequestedRedetermination)` | `role_determination.dart` |
| Priority recompute | `resortChecklistSetForRole` | `pair_priority.dart` |

## Граничные случаи

- 3PCC: role conflict при restart.
- Смена роли → пересчёт pair priority (§6.1.2.3).
- Смена роли → меняется nominating responsibility (§8).

## Implementation status

- [x] `determineInitialRole` — full/lite матрица (R1–R3)
- [x] `generateTiebreaker` — 64-bit (R7)
- [x] `mayRedetermineRoleOnRestart` / `resolveRoleOnRestart` (R5)
- [x] Тесты: full/lite матрицы + restart
- [x] Role switch (§7.2.5.1) → `resortChecklistSetForRole`
- [x] R6 peer redetermination через `peerRequestedRedetermination`

## Чеклист для ИИ-ревью

```
[x] Initiator flag передаётся явно
[x] Peer lite/full известен до determineRole
[x] Tiebreaker отделён от role storage
[x] Role switch (§7.2.5.1) вызывает recompute priorities
```
