import 'package:ice/src/types/candidate_pair.dart';

/// Элемент triggered-check queue с nomination metadata.
///
/// RFC 8445
/// [§6.1.4.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.1),
/// [§8.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.1).
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
final class TriggeredCheckEntry {
  const TriggeredCheckEntry({
    required this.pair,
    this.nominate = false,
    this.pendingControlledNomination = false,
  });

  final CandidatePair pair;
  final bool nominate;
  final bool pendingControlledNomination;
}

/// FIFO triggered-check queue per checklist.
///
/// RFC 8445
/// [§6.1.4.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.1);
/// enqueue при triggered check — §7.3.1.4.
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
final class TriggeredCheckQueue {
  TriggeredCheckQueue();

  final List<TriggeredCheckEntry> _entries = [];

  /// Пуста ли triggered-check очередь.
  bool get isEmpty => _entries.isEmpty;

  /// Число пар в triggered-check очереди.
  int get length => _entries.length;

  /// Добавляет пару, если её ещё нет в очереди.
  ///
  /// RFC 8445
  /// [§7.3.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.4).
  void enqueue(
    CandidatePair pair, {
    bool nominate = false,
    bool pendingControlledNomination = false,
  }) {
    for (final queued in _entries) {
      if (_samePair(queued.pair, pair)) {
        return;
      }
    }
    _entries.add(
      TriggeredCheckEntry(
        pair: pair,
        nominate: nominate,
        pendingControlledNomination: pendingControlledNomination,
      ),
    );
  }

  /// Извлекает следующую пару (FIFO).
  ///
  /// RFC 8445
  /// [§6.1.4.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.1).
  TriggeredCheckEntry? popEntry() {
    if (_entries.isEmpty) {
      return null;
    }
    return _entries.removeAt(0);
  }

  /// Извлекает пару без nomination metadata.
  CandidatePair? pop() => popEntry()?.pair;

  /// Удаляет пары указанного component при freeing candidates.
  ///
  /// RFC 8445
  /// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
  void removePairsForComponent(int componentId) {
    final kept = <TriggeredCheckEntry>[];
    for (final entry in _entries) {
      if (entry.pair.local.componentId == componentId) {
        continue;
      }
      kept.add(entry);
    }
    _entries
      ..clear()
      ..addAll(kept);
  }

  bool _samePair(CandidatePair a, CandidatePair b) =>
      a.local == b.local && a.remote == b.remote;
}

/// Создаёт пустые triggered-очереди для каждого checklist stream.
///
/// RFC 8445
/// [§6.1.4.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.1).
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
Map<String, TriggeredCheckQueue> createTriggeredQueues(List<String> streamIds) {
  final queues = <String, TriggeredCheckQueue>{};
  for (final streamId in streamIds) {
    queues[streamId] = TriggeredCheckQueue();
  }
  return queues;
}
