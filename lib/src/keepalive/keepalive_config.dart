/// Конфигурация keepalive интервала Tr (§11).
final class KeepaliveConfig {
  const KeepaliveConfig({this.tr = defaultTr});

  final Duration tr;

  static const defaultTr = Duration(seconds: 15);
  static const minTr = Duration(seconds: 15);

  /// Нормализует Tr: MUST NOT < 15s (§11).
  Duration resolvedTr() => tr < minTr ? minTr : tr;
}
