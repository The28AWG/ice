import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/types/pair_state.dart';

/// Ta и RTO таймеры ICE (transaction pacing и retransmission).
///
/// RFC 8445
/// [§14](https://datatracker.ietf.org/doc/html/rfc8445#section-14).
///
/// Spec: `docs/spec/sections/14_ta_rto.md`.
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.

/// Default Ta — 50 ms.
///
/// RFC 8445
/// [§14.2](https://datatracker.ietf.org/doc/html/rfc8445#section-14.2).
const defaultTa = Duration(milliseconds: 50);

/// Minimum RTO — 500 ms.
///
/// RFC 8445
/// [§14.3](https://datatracker.ietf.org/doc/html/rfc8445#section-14.3).
const minRto = Duration(milliseconds: 500);

/// Выбирает max(local, remote) proposed Ta.
///
/// RFC 8445
/// [§14.2](https://datatracker.ietf.org/doc/html/rfc8445#section-14.2).
///
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
Duration resolveTa({Duration? local, Duration? remote}) {
  final localTa = local ?? defaultTa;
  final remoteTa = remote ?? defaultTa;
  return localTa > remoteTa ? localTa : remoteTa;
}

/// Вычисляет gathering RTO.
///
/// RFC 8445
/// [§14.3](https://datatracker.ietf.org/doc/html/rfc8445#section-14.3).
///
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
Duration computeGatheringRto(Duration ta, int numSrflxRelayCandidates) {
  final ms = ta.inMilliseconds * numSrflxRelayCandidates;
  if (ms < minRto.inMilliseconds) {
    return minRto;
  }
  return Duration(milliseconds: ms);
}

/// Вычисляет connectivity check RTO.
///
/// RFC 8445
/// [§14.3](https://datatracker.ietf.org/doc/html/rfc8445#section-14.3).
///
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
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

/// N — общее число connectivity checks в checklist set.
///
/// RFC 8445
/// [§14.3](https://datatracker.ietf.org/doc/html/rfc8445#section-14.3).
///
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
int countTotalConnectivityChecks(ChecklistSet set) {
  var count = 0;
  for (final checklist in set.checklists) {
    count += checklist.pairs.length;
  }
  return count;
}

/// Считает Waiting и In-Progress пары в checklist set.
///
/// RFC 8445
/// [§14.3](https://datatracker.ietf.org/doc/html/rfc8445#section-14.3).
///
/// Tests: `test/spec/rfc_14_ta_rto_test.dart`.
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
