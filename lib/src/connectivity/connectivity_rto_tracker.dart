import 'dart:typed_data';

import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/ta_rto.dart';

/// Запись pending check с динамическим RTO (§14.3).
final class PendingCheckRtoEntry {
  const PendingCheckRtoEntry({required this.pending, required this.deadline});

  final PendingConnectivityCheck pending;
  final DateTime deadline;
}

/// Отслеживает RTO для in-flight connectivity checks (§14.3).
final class ConnectivityRtoTracker {
  ConnectivityRtoTracker({required this.ta, this.totalChecks = 0});

  Duration ta;
  int totalChecks;
  final List<PendingCheckRtoEntry> _entries = [];

  /// Регистрирует отправленный check; RTO пересчитывается per transaction.
  void register({
    required PendingConnectivityCheck pending,
    required ChecklistSet checklistSet,
    required DateTime now,
  }) {
    final active = countActivePairs(checklistSet);
    final rto = computeCheckRto(
      ta: ta,
      totalChecks: totalChecks,
      numWaiting: active.waiting,
      numInProgress: active.inProgress,
    );
    _entries.add(
      PendingCheckRtoEntry(pending: pending, deadline: now.add(rto)),
    );
  }

  /// Pending checks с истёкшим RTO (§7.2.5.2.3).
  List<PendingConnectivityCheck> collectExpired(DateTime now) {
    final expired = <PendingConnectivityCheck>[];
    final kept = <PendingCheckRtoEntry>[];
    for (final entry in _entries) {
      if (!now.isBefore(entry.deadline)) {
        expired.add(entry.pending);
        continue;
      }
      kept.add(entry);
    }
    _entries
      ..clear()
      ..addAll(kept);
    return expired;
  }

  /// Все in-flight checks с активным RTO (§14.3).
  Iterable<PendingConnectivityCheck> get pendingChecks sync* {
    for (final entry in _entries) {
      yield entry.pending;
    }
  }

  /// Ищет pending check по STUN transaction ID (§14.3).
  PendingConnectivityCheck? findByTransactionId(Uint8List transactionId) {
    for (final entry in _entries) {
      if (_bytesEqual(entry.pending.transactionId, transactionId)) {
        return entry.pending;
      }
    }
    return null;
  }

  /// Удаляет pending check после ответа или timeout (§14.3).
  void remove(PendingConnectivityCheck pending) {
    final kept = <PendingCheckRtoEntry>[];
    for (final entry in _entries) {
      if (_samePending(entry.pending, pending)) {
        continue;
      }
      kept.add(entry);
    }
    _entries
      ..clear()
      ..addAll(kept);
  }

  /// Очищает все pending checks (например после restart).
  void clear() {
    _entries.clear();
  }

  bool _samePending(PendingConnectivityCheck a, PendingConnectivityCheck b) =>
      a.streamId == b.streamId &&
      a.pair.local == b.pair.local &&
      a.pair.remote == b.pair.remote &&
      _bytesEqual(a.transactionId, b.transactionId);

  bool _bytesEqual(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}
