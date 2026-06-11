import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/nomination/ice_options.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/pair_state.dart';

/// План nomination connectivity check с USE-CANDIDATE.
///
/// RFC 8445
/// [§8.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.1).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
final class NominationPlan {
  /// Создаёт план nomination check.
  const NominationPlan({required this.streamId, required this.pair});

  /// Media stream ID.
  final String streamId;

  /// Candidate pair для nomination (Waiting + USE-CANDIDATE).
  final CandidatePair pair;
}

/// Выбирает valid pair для nomination (highest pair priority).
///
/// RFC 8445
/// [§8.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.1).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
CandidatePair? selectPairForNomination({
  required ValidList validList,
  required int componentId,
  required IceRole localRole,
}) {
  if (localRole != IceRole.controlling) {
    return null;
  }
  if (validList.hasNominatedForComponent(componentId)) {
    return null;
  }

  CandidatePair? best;
  var bestPriority = -1;
  for (final pair in validList.pairs) {
    if (pair.local.componentId != componentId || pair.nominated) {
      continue;
    }
    final priority = computePairPriorityForRole(
      local: pair.local,
      remote: pair.remote,
      localRole: localRole,
    );
    if (priority > bestPriority) {
      bestPriority = priority;
      best = pair;
    }
  }
  return best;
}

/// Следующий component без nomination в valid list.
///
/// RFC 8445
/// [§8.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.1).
///
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
int? nextComponentForNomination(ValidList validList) {
  for (final componentId in validList.componentIds()) {
    if (!validList.hasNominatedForComponent(componentId)) {
      return componentId;
    }
  }
  return null;
}

/// Готовит nomination: enqueue triggered check + USE-CANDIDATE.
///
/// RFC 8445
/// [§8.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.1).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
NominationPlan? prepareNomination({
  required String streamId,
  required ValidList validList,
  required IceRole localRole,
  required TriggeredCheckQueue triggeredQueue,
}) {
  final componentId = nextComponentForNomination(validList);
  if (componentId == null) {
    return null;
  }

  final pair = selectPairForNomination(
    validList: validList,
    componentId: componentId,
    localRole: localRole,
  );
  if (pair == null) {
    return null;
  }

  final waiting = pair.copyWith(state: PairState.waiting);
  triggeredQueue.enqueue(waiting, nominate: true);
  return NominationPlan(streamId: streamId, pair: waiting);
}

/// Разрешает selected pair при aggressive nomination.
///
/// RFC 8445
/// [§8.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.1);
/// RFC 5245 (ICE-2 option).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
CandidatePair? resolveSelectedPair({
  required ValidList validList,
  required int componentId,
  required IceRole localRole,
  required Set<String> iceOptions,
}) {
  final nominated = validList.nominatedPairsForComponent(componentId);
  if (nominated.isEmpty) {
    return null;
  }
  if (nominated.length == 1 || IceOptions.supportsIce2(iceOptions)) {
    return nominated.first;
  }

  CandidatePair? best;
  var bestPriority = -1;
  for (final pair in nominated) {
    final priority = computePairPriorityForRole(
      local: pair.local,
      remote: pair.remote,
      localRole: localRole,
    );
    if (priority > bestPriority) {
      bestPriority = priority;
      best = pair;
    }
  }
  return best;
}
