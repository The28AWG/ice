/// Конфигурация построения checklist (§6.1.2.5).
final class ChecklistConfig {
  const ChecklistConfig({this.maxPairs = defaultMaxPairs});

  /// RFC 8445 §6.1.2.5 — default limit 100.
  static const defaultMaxPairs = 100;

  final int maxPairs;
}
