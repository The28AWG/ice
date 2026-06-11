/// Политика завершения ICE при Failed checklist (§8.1.2 R13).
///
/// RFC 8445
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Spec: `docs/spec/sections/6_1_3_ice_state.md`.
/// Tests: `test/spec/rfc_6_1_3_ice_state_test.dart`.
enum IceSessionFailurePolicy {
  /// Продолжать, пока есть Running/Completed checklists (RFC default).
  continueUnlessAllFailed,

  /// Завершить сессию при первом Failed checklist.
  failOnAnyChecklistFailed,
}
