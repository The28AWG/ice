import 'package:ice/src/types/candidate_pair.dart';

/// Valid list для одного checklist (§7.2.5.3.2).
final class ValidList {
  const ValidList({this.pairs = const []});

  final List<CandidatePair> pairs;

  /// Копия с переопределёнными полями.
  ValidList copyWith({List<CandidatePair>? pairs}) =>
      ValidList(pairs: pairs ?? this.pairs);

  /// Есть ли пара в valid list (§7.2.5.3.2).
  bool containsPair(CandidatePair target) {
    for (final pair in pairs) {
      if (pair.local == target.local && pair.remote == target.remote) {
        return true;
      }
    }
    return false;
  }

  /// Добавляет Succeeded-пару, если её ещё нет (§7.2.5.3.2).
  ValidList addPair(CandidatePair pair) {
    if (containsPair(pair)) {
      return this;
    }
    return copyWith(pairs: [...pairs, pair.copyWith(nominated: false)]);
  }

  /// Удаляет пару из valid list (§7.2.5.3.2).
  ValidList removePair(CandidatePair target) {
    final kept = <CandidatePair>[];
    for (final pair in pairs) {
      if (pair.local == target.local && pair.remote == target.remote) {
        continue;
      }
      kept.add(pair);
    }
    return copyWith(pairs: kept);
  }

  /// Есть ли valid pair для component (§7.2.5.3.2).
  bool hasValidPairForComponent(int componentId) {
    for (final pair in pairs) {
      if (pair.local.componentId == componentId) {
        return true;
      }
    }
    return false;
  }

  /// Есть ли nominated pair для component (§8.1.1).
  bool hasNominatedForComponent(int componentId) {
    for (final pair in pairs) {
      if (pair.local.componentId == componentId && pair.nominated) {
        return true;
      }
    }
    return false;
  }

  /// Множество component ID из valid list.
  Set<int> componentIds() {
    final ids = <int>{};
    for (final pair in pairs) {
      ids.add(pair.local.componentId);
    }
    return ids;
  }

  /// Помечает пару как nominated (§8.1.1).
  ValidList markPairNominated(CandidatePair target) {
    final updated = <CandidatePair>[];
    for (final pair in pairs) {
      if (pair.local == target.local && pair.remote == target.remote) {
        updated.add(pair.copyWith(nominated: true));
      } else {
        updated.add(pair);
      }
    }
    return copyWith(pairs: updated);
  }

  /// Nominated пары для указанного component (§8.1.1).
  List<CandidatePair> nominatedPairsForComponent(int componentId) {
    final result = <CandidatePair>[];
    for (final pair in pairs) {
      if (pair.local.componentId == componentId && pair.nominated) {
        result.add(pair);
      }
    }
    return result;
  }
}

/// Valid lists per stream (§7.2.5.3.2).
final class ValidListSet {
  const ValidListSet({this.lists = const {}});

  final Map<String, ValidList> lists;

  /// Valid list для stream или пустой по умолчанию (§7.2.5.3.2).
  ValidList validListFor(String streamId) =>
      lists[streamId] ?? const ValidList();

  /// Копия с обновлённым valid list для stream (§7.2.5.3.2).
  ValidListSet withValidList(String streamId, ValidList list) {
    final updated = Map<String, ValidList>.of(lists);
    updated[streamId] = list;
    return ValidListSet(lists: updated);
  }
}
