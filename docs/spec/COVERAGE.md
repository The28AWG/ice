# Покрытие RFC 8445 spec-контекстами

Легенда: ✅ отдельный spec | 🔶 частично (в другом файле) | ➖ вне scope библиотеки | 📖 справочно

## Нормативные разделы (реализация)

| § | Название | Spec | Статус |
|---|----------|------|--------|
| 4 | Terminology | `4_terminology.md` | ✅ |
| 5.1.1 | Gathering (full) | `5_1_1_gathering.md` | ✅ |
| 5.1.2 | Prioritizing | `5_1_2_1_priority_formula.md` | ✅ |
| 5.1.3 | Redundant candidates | `5_1_3_redundant.md` | ✅ |
| 5.2 | Lite gathering | `5_2_lite_gathering.md` | ✅ |
| 5.3 | Candidate exchange | `5_3_candidate_exchange.md` | ✅ |
| 5.4 | ICE mismatch | `5_4_ice_mismatch.md` | ✅ (hook) |
| 6.1.1 | Determining role | `6_1_1_role.md` | ✅ |
| 6.1.2.1 | Checklist state | `6_1_2_1_checklist_state.md` | ✅ |
| 6.1.2.2 | Forming pairs | `6_1_2_2_forming_pairs.md` | ✅ |
| 6.1.2.3 | Pair priority | `6_1_2_3_pair_priority.md` | ✅ |
| 6.1.2.4–5 | Prune & limit | `6_1_2_2_forming_pairs.md` | ✅ |
| 6.1.2.6 | Pair states | `6_1_2_6_pair_states.md` | ✅ |
| 6.1.3 | ICE state | `6_1_3_ice_state.md` | ✅ |
| 6.1.4 | Scheduling checks | `6_1_4_scheduling.md` | ✅ |
| 6.2 | Lite processing | `6_2_lite_processing.md` | ✅ |
| 7.1 | STUN extensions (usage) | `7_1_stun_extensions.md` | ✅ |
| 7.2.1 | TURN permissions | `7_2_stun_client.md` | ✅ |
| 7.2.2 | Credentials | `7_1_stun_extensions.md` | ✅ |
| 7.2.3 | Diffserv | `7_2_stun_client.md` | ✅ |
| 7.2.4 | Sending request | `7_2_stun_client.md` | ✅ |
| 7.2.5 | Processing response | `7_2_5_response.md` | ✅ |
| 7.2.5.1 | Role conflict (client) | `7_2_5_1_role_conflict.md` | ✅ |
| 7.3 | STUN server (base) | `7_3_stun_server.md` | ✅ |
| 7.3.1.1 | Role conflict (server) | `7_2_5_1_role_conflict.md` | ✅ |
| 7.3.1.2 | Mapped addresses | `7_3_stun_server.md` | ✅ |
| 7.3.1.3 | Remote prflx | `7_3_stun_server.md` | ✅ |
| 7.3.1.4 | Triggered checks | `7_3_1_4_triggered_checks.md` | ✅ |
| 7.3.1.5 | Nominated flag (server) | `7_3_stun_server.md` | ✅ |
| 7.3.2 | Lite server | `7_3_2_lite_server.md` | ✅ |
| 8.1 | Nominating (full) | `8_1_nominating.md` | ✅ |
| 8.2 | Lite concluding | `8_2_lite_concluding.md` | ✅ |
| 8.3 | Freeing candidates | `8_3_freeing_candidates.md` | ✅ |
| 9 | ICE restarts | `9_restart.md` | ✅ |
| 10 | ice2 option | `8_1_nominating.md` | ✅ |
| 11 | Keepalives | `11_keepalives.md` | ✅ |
| 12 | Data handling | `12_data_handling.md` | ✅ |
| 14 | Ta and RTO | `14_ta_rto.md` | ✅ |
| 15.1 | Example IPv4 | `15_examples.md` | ✅ |
| 15.2 | Example IPv6 | `15_examples.md` | ✅ |
| 16.1 | STUN wire format | `16_stun_attributes.md` | ✅ |
| 16.2 | Error 487 | `7_2_5_1_role_conflict.md` | ✅ |

## Вне scope `ice` пакета

| § | Причина |
|---|---------|
| 1–2 | Введение / обзор |
| 3 | ICE usage — signaling protocol (SDP, SIP) |
| 13 | Extensibility — общие рекомендации |
| 17 | Operational considerations |
| 18 | IAB considerations |
| 19 | Security — учитывать при дизайне, не процедуры |
| 20 | IANA — константы в `16_stun_attributes.md` |
| 21–22 | Changelog / references |
| Appendices A–C | Пояснения, не процедуры |

## Известные объединения

- **§6.1.2.4–5** в `6_1_2_2_forming_pairs.md` — один pipeline checklist builder.
- **§7.2.2** в `7_1_stun_extensions.md` — credentials + attributes в одном STUN request.
- **§7.3.1.1** в `7_2_5_1_role_conflict.md` — client/server role conflict пара.
- **§10** в `8_1_nominating.md` — ice2 рядом с nomination.
