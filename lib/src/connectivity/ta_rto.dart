import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/types/pair_state.dart';

/// Ta и RTO для ICE (§14).

/// RFC 8445 §14.2 — default Ta 50ms.
const defaultTa = Duration(milliseconds: 50);

/// RFC 8445 §14.3 — minimum RTO 500ms.
const minRto = Duration(milliseconds: 500);

/// Выбирает max(local, remote) proposed Ta (§14.2).
Duration resolveTa({Duration? local, Duration? remote}) {
  final localTa = local ?? defaultTa;
  final remoteTa = remote ?? defaultTa;
  return localTa > remoteTa ? localTa : remoteTa;
}

/// Gathering RTO (§14.3).
Duration computeGatheringRto(Duration ta, int numSrflxRelayCandidates) {
  final ms = ta.inMilliseconds * numSrflxRelayCandidates;
  if (ms < minRto.inMilliseconds) {
    return minRto;
  }
  return Duration(milliseconds: ms);
}

/// Connectivity check RTO (§14.3).
Duration computeCheckRto({
  required Duration ta,
  required int totalChecks,
  required int numWaiting,
  required int numInProgress,
}) {
  final active = numWaiting + numInProgress;
  final ms = ta.inMilliseconds * totalChecks * active;
  if (ms < minRto.inMilliseconds) {
    return minRto;
  }
  return Duration(milliseconds: ms);
}

/// N — общее число connectivity checks в checklist set (§14.3).
int countTotalConnectivityChecks(ChecklistSet set) {
  var count = 0;
  for (final checklist in set.checklists) {
    count += checklist.pairs.length;
  }
  return count;
}

/// Считает Waiting/In-Progress пары в checklist set.
({int waiting, int inProgress}) countActivePairs(ChecklistSet set) {
  var waiting = 0;
  var inProgress = 0;
  for (final checklist in set.checklists) {
    for (final pair in checklist.pairs) {
      if (pair.state == PairState.waiting) {
        waiting++;
      } else if (pair.state == PairState.inProgress) {
        inProgress++;
      }
    }
  }
  return (waiting: waiting, inProgress: inProgress);
}
