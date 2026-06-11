/// Состояние checklist для data stream (§6.1.2.1).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§6.1.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.1).
///
/// Spec: `docs/spec/sections/6_1_2_1_checklist_state.md`.
/// Tests: `test/spec/rfc_6_1_2_1_checklist_state_test.dart`.
enum ChecklistState { running, completed, failed }
