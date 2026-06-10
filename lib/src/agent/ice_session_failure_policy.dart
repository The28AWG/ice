/// Политика завершения ICE при Failed checklist (§8.1.2 R13).
enum IceSessionFailurePolicy {
  /// Продолжать, пока есть Running/Completed checklists (RFC default).
  continueUnlessAllFailed,

  /// Завершить сессию при первом Failed checklist.
  failOnAnyChecklistFailed,
}
