import 'package:ice/src/connectivity/ta_rto.dart';

/// Injectable Ta timer без dart:async Timer (§14.2, §6.1.4.2).
///
/// Первый check после init — отдельно через [runAgentInitialConnectivityCheck];
/// последующие — по истечении Ta после [recordTick].
final class TaTimer {
  TaTimer({Duration? ta, this._lastTickAt}) : _ta = ta ?? defaultTa;

  Duration _ta;
  DateTime? _lastTickAt;

  /// Текущее значение Ta pacing timer (§14.2).
  Duration get ta => _ta;

  /// Обновляет Ta после измерения RTT (§14.2).
  void setTa(Duration value) {
    _ta = value;
  }

  /// Прошло ли Ta с последнего tick (не включает initial check).
  bool isDue(DateTime now) {
    final last = _lastTickAt;
    if (last == null) {
      return false;
    }
    return now.difference(last) >= _ta;
  }

  /// Время до следующего Ta tick; [Duration.zero] если уже due.
  Duration timeUntilDue(DateTime now) {
    final last = _lastTickAt;
    if (last == null) {
      return _ta;
    }
    final elapsed = now.difference(last);
    if (elapsed >= _ta) {
      return Duration.zero;
    }
    return _ta - elapsed;
  }

  /// Регистрирует Ta tick (после initial или scheduled check).
  void recordTick(DateTime now) {
    _lastTickAt = now;
  }

  /// Сброс после ICE restart (§9).
  void reset() {
    _lastTickAt = null;
  }
}
