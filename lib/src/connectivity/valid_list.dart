import 'package:ice/src/types/candidate_pair.dart';

/// Valid list для одного checklist (§7.2.5.3.2).
final class ValidList {
  const ValidList({this.pairs = const []});

  final List<CandidatePair> pairs;

  ValidList copyWith({List<CandidatePair>? pairs}) =>
      ValidList(pairs: pairs ?? this.pairs);

  bool containsPair(CandidatePair target) {
    for (final pair in pairs) {
      if (pair.local == target.local && pair.remote == target.remote) {
        return true;
      }
    }
    return false;
  }

  ValidList addPair(CandidatePair pair) {
    if (containsPair(pair)) {
      return this;
    }
    return copyWith(pairs: [...pairs, pair.copyWith(nominated: false)]);
  }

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

  bool hasValidPairForComponent(int componentId) {
    for (final pair in pairs) {
      if (pair.local.componentId == componentId) {
        return true;
      }
    }
    return false;
  }

  bool hasNominatedForComponent(int componentId) {
    for (final pair in pairs) {
      if (pair.local.componentId == componentId && pair.nominated) {
        return true;
      }
    }
    return false;
  }

  Set<int> componentIds() {
    final ids = <int>{};
    for (final pair in pairs) {
      ids.add(pair.local.componentId);
    }
    return ids;
  }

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

  ValidList validListFor(String streamId) =>
      lists[streamId] ?? const ValidList();

  ValidListSet withValidList(String streamId, ValidList list) {
    final updated = Map<String, ValidList>.of(lists);
    updated[streamId] = list;
    return ValidListSet(lists: updated);
  }
}
