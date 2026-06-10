# RFC 8445 — индекс spec-контекстов

Полная матрица покрытия: [COVERAGE.md](COVERAGE.md)

## §5 Gathering & Exchange

| § | Тема | Spec | Модуль |
|---|------|------|--------|
| 4 | Terminology | `sections/4_terminology.md` | `types/` |
| 5.1.1 | Gathering (full) | `sections/5_1_1_gathering.md` | `gathering/` |
| 5.1.2 | Prioritizing | `sections/5_1_2_1_priority_formula.md` | `gathering/` |
| 5.1.3 | Redundant | `sections/5_1_3_redundant.md` | `gathering/` |
| 5.2 | Lite gathering | `sections/5_2_lite_gathering.md` | `gathering/` |
| 5.3 | Candidate exchange | `sections/5_3_candidate_exchange.md` | `types/` |
| 5.4 | ICE mismatch | `sections/5_4_ice_mismatch.md` | `types/` |

## §6 Processing

| § | Тема | Spec | Модуль |
|---|------|------|--------|
| 6.1.1 | Role | `sections/6_1_1_role.md` | `agent/` |
| 6.1.2.1 | Checklist state | `sections/6_1_2_1_checklist_state.md` | `checklist/` |
| 6.1.2.2–5 | Pairs, prune, limit | `sections/6_1_2_2_forming_pairs.md` | `checklist/` |
| 6.1.2.3 | Pair priority | `sections/6_1_2_3_pair_priority.md` | `checklist/` |
| 6.1.2.6 | Pair states | `sections/6_1_2_6_pair_states.md` | `checklist/` |
| 6.1.3 | ICE state | `sections/6_1_3_ice_state.md` | `agent/` |
| 6.1.4 | Scheduling | `sections/6_1_4_scheduling.md` | `connectivity/` |
| 6.2 | Lite processing | `sections/6_2_lite_processing.md` | `agent/` |

## §7 Connectivity Checks

| § | Тема | Spec | Модуль |
|---|------|------|--------|
| 7.1 | STUN extensions (usage) | `sections/7_1_stun_extensions.md` | `connectivity/` |
| 7.2 | STUN client | `sections/7_2_stun_client.md` | `connectivity/` |
| 7.2.5 | Response processing | `sections/7_2_5_response.md` | `connectivity/` |
| 7.2.5.1 | Role conflict | `sections/7_2_5_1_role_conflict.md` | `connectivity/` |
| 7.3 | STUN server (full) | `sections/7_3_stun_server.md` | `connectivity/` |
| 7.3.1.4 | Triggered checks | `sections/7_3_1_4_triggered_checks.md` | `connectivity/` |
| 7.3.2 | Lite server | `sections/7_3_2_lite_server.md` | `connectivity/` |
| 16.1 | STUN wire format | `sections/16_stun_attributes.md` | `connectivity/` |

## §8–§15 Lifecycle

| § | Тема | Spec | Модуль |
|---|------|------|--------|
| 8.1 + 10 | Nominating, ice2 | `sections/8_1_nominating.md` | `nomination/` |
| 8.2 | Lite concluding | `sections/8_2_lite_concluding.md` | `nomination/` |
| 8.3 | Freeing candidates | `sections/8_3_freeing_candidates.md` | `agent/` |
| 9 | ICE restart | `sections/9_restart.md` | `restart/` |
| 11 | Keepalives | `sections/11_keepalives.md` | `keepalive/` |
| 12 | Data handling | `sections/12_data_handling.md` | `transport/` |
| 14 | Ta and RTO | `sections/14_ta_rto.md` | `connectivity/` |
| 15 | Examples | `sections/15_examples.md` | `test/fixtures/` |

## Фазы реализации

1. **Типы** (§4, §5.3) + приоритеты (§5.1.2, §6.1.2.3)
2. **Чеклисты** (§6.1.2) + состояния (§6.1.2.1, §6.1.2.6, §6.1.3)
3. **Connectivity** (§6.1.4, §7, §14, §16)
4. **Номинация** (§8) + data (§12)
5. **Restart, keepalive, cleanup** (§9, §11, §8.3)
6. **Lite paths** (§5.2, §6.2, §7.3.2, §8.2)
7. **Сверка** (§15)
