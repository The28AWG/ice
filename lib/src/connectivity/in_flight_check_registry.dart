import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/types/candidate_pair.dart';

/// Реестр in-flight checks для cancel без failure (§7.3.1.4).
final class InFlightCheckRegistry {
  final Map<String, PendingConnectivityCheck> _active = {};
  final Set<String> _cancelled = {};

  /// Регистрирует отправленный check.
  void register(PendingConnectivityCheck pending) {
    _active[_pairKey(pending.streamId, pending.pair)] = pending;
  }

  /// Отменяет in-progress check для пары (§7.3.1.4).
  PendingConnectivityCheck? cancelPair({
    required String streamId,
    required CandidatePair pair,
  }) {
    final pending = _active[_pairKey(streamId, pair)];
    if (pending == null) {
      return null;
    }
    _cancelled.add(_pendingKey(pending));
    return pending;
  }

  /// Помечен ли check как отменённый без failure (§7.3.1.4).
  bool isCancelled(PendingConnectivityCheck pending) =>
      _cancelled.contains(_pendingKey(pending));

  /// Снимает пару из реестра после завершения check (§7.3.1.4).
  void clear(PendingConnectivityCheck pending) {
    _active.remove(_pairKey(pending.streamId, pending.pair));
    _cancelled.remove(_pendingKey(pending));
  }

  String _pairKey(String streamId, CandidatePair pair) =>
      '$streamId:${pair.local}:${pair.remote}';

  String _pendingKey(PendingConnectivityCheck pending) {
    final tx = pending.transactionId;
    final parts = <String>[];
    for (final byte in tx) {
      parts.add(byte.toString());
    }
    return '${_pairKey(pending.streamId, pending.pair)}:${parts.join(',')}';
  }
}
