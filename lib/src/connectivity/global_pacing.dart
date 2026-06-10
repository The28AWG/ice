/// Global pacing: не более 1 STUN tx / 5ms (§14.2).
final class GlobalPacingLimiter {
  GlobalPacingLimiter({this.minInterval = const Duration(milliseconds: 5)});

  final Duration minInterval;
  DateTime? _lastTransmitAt;

  /// Возвращает задержку до разрешённой передачи.
  Duration delayUntilAllowed([DateTime? now]) {
    final current = now ?? DateTime.now();
    final last = _lastTransmitAt;
    if (last == null) {
      return Duration.zero;
    }
    final elapsed = current.difference(last);
    if (elapsed >= minInterval) {
      return Duration.zero;
    }
    return minInterval - elapsed;
  }

  /// Регистрирует передачу пакета.
  void recordTransmit([DateTime? now]) {
    _lastTransmitAt = now ?? DateTime.now();
  }
}
