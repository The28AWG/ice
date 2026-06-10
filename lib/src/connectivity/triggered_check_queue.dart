import 'package:ice/src/types/candidate_pair.dart';

/// Элемент triggered-check queue (§6.1.4.1, §8.1.1).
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

/// FIFO triggered-check queue per checklist (§6.1.4.1).
final class TriggeredCheckQueue {
  TriggeredCheckQueue();

  final List<TriggeredCheckEntry> _entries = [];

  bool get isEmpty => _entries.isEmpty;

  int get length => _entries.length;

  /// Добавляет пару, если её ещё нет в очереди.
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
  TriggeredCheckEntry? popEntry() {
    if (_entries.isEmpty) {
      return null;
    }
    return _entries.removeAt(0);
  }

  /// Извлекает пару без metadata.
  CandidatePair? pop() => popEntry()?.pair;

  /// Удаляет пары указанного component (§8.1.2).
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

/// Создаёт пустые triggered-очереди для каждого checklist.
Map<String, TriggeredCheckQueue> createTriggeredQueues(
  List<String> streamIds,
) {
  final queues = <String, TriggeredCheckQueue>{};
  for (final streamId in streamIds) {
    queues[streamId] = TriggeredCheckQueue();
  }
  return queues;
}
