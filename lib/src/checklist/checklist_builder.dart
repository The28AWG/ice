import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_config.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/checklist/pair_state_machine.dart';
import 'package:ice/src/types/address_family.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';

/// Формирует candidate pairs из local и remote кандидатов.
///
/// RFC 8445
/// [§6.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.2):
/// одна component ID и совместимое семейство адресов.
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
List<CandidatePair> formCandidatePairs({
  required List<Candidate> local,
  required List<Candidate> remote,
}) {
  final pairs = <CandidatePair>[];
  for (final localCandidate in local) {
    for (final remoteCandidate in remote) {
      if (localCandidate.componentId != remoteCandidate.componentId) {
        continue;
      }
      if (!canPairAddresses(
        localCandidate.address.host,
        remoteCandidate.address.host,
      )) {
        continue;
      }
      pairs.add(CandidatePair(local: localCandidate, remote: remoteCandidate));
    }
  }
  return pairs;
}

/// Заменяет reflexive local-кандидата на его base address.
///
/// RFC 8445
/// [§6.1.2.4](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.4).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
CandidatePair replaceReflexiveWithBase(CandidatePair pair) {
  final local = pair.local;
  if (!local.isReflexive) {
    return pair;
  }
  final baseAddress = local.base;
  return pair.copyWith(local: local.copyWith(address: baseAddress));
}

/// Удаляет redundant пары после сортировки по pair priority.
///
/// RFC 8445
/// [§6.1.2.4](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.4).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
List<CandidatePair> pruneRedundantPairs(List<CandidatePair> sortedPairs) {
  final result = <CandidatePair>[];
  for (final pair in sortedPairs) {
    final effective = replaceReflexiveWithBase(pair);
    var redundant = false;
    for (final kept in result) {
      final keptEffective = replaceReflexiveWithBase(kept);
      if (keptEffective.local.base == effective.local.base &&
          keptEffective.remote.address == effective.remote.address) {
        redundant = true;
        break;
      }
    }
    if (!redundant) {
      result.add(pair);
    }
  }
  return result;
}

/// Ограничивает число пар в checklist set до [ChecklistConfig.maxPairs].
///
/// RFC 8445
/// [§6.1.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.5).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
ChecklistSet enforcePairLimit({
  required ChecklistSet set,
  required IceRole localRole,
  ChecklistConfig config = const ChecklistConfig(),
}) {
  var current = set;
  while (current.totalPairs > config.maxPairs) {
    current = _removeLowestPriorityPair(current, localRole);
  }
  return current;
}

ChecklistSet _removeLowestPriorityPair(ChecklistSet set, IceRole localRole) {
  final location = _findLowestPriorityPairLocation(set, localRole);
  if (location == null) {
    return set;
  }
  final (checklistIndex, pairIndex) = location;
  final checklist = set.checklists[checklistIndex];
  final newPairs = List<CandidatePair>.of(checklist.pairs)..removeAt(pairIndex);
  final checklists = List<Checklist>.of(set.checklists);
  checklists[checklistIndex] = checklist.copyWith(pairs: newPairs);
  return ChecklistSet(checklists: checklists);
}

(int checklistIndex, int pairIndex)? _findLowestPriorityPairLocation(
  ChecklistSet set,
  IceRole localRole,
) {
  int? bestChecklist;
  int? bestPair;
  int? bestPriority;

  for (var i = 0; i < set.checklists.length; i++) {
    final pairs = set.checklists[i].pairs;
    for (var j = 0; j < pairs.length; j++) {
      final priority = computePairPriorityForRole(
        local: pairs[j].local,
        remote: pairs[j].remote,
        localRole: localRole,
      );
      if (bestPriority == null || priority < bestPriority) {
        bestPriority = priority;
        bestChecklist = i;
        bestPair = j;
        continue;
      }
      if (priority == bestPriority &&
          set.checklists[i].pairs.length >
              set.checklists[bestChecklist!].pairs.length) {
        bestChecklist = i;
        bestPair = j;
      }
    }
  }
  if (bestChecklist == null || bestPair == null) {
    return null;
  }
  return (bestChecklist, bestPair);
}

/// Помечает default local/remote пары флагом [CandidatePair.isDefault].
///
/// RFC 8445
/// [§6.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.2).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
List<CandidatePair> markDefaultPairs({
  required List<CandidatePair> pairs,
  required Map<int, Candidate> localDefaults,
  required Map<int, Candidate> remoteDefaults,
}) {
  final result = <CandidatePair>[];
  for (final pair in pairs) {
    final componentId = pair.local.componentId;
    final localDefault = localDefaults[componentId];
    final remoteDefault = remoteDefaults[componentId];
    final isDefault =
        localDefault != null &&
        remoteDefault != null &&
        pair.local.address == localDefault.address &&
        pair.remote.address == remoteDefault.address;
    result.add(pair.copyWith(isDefault: isDefault));
  }
  return result;
}

/// Вход построения одного checklist для data stream.
///
/// RFC 8445
/// [§6.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
final class ChecklistBuildInput {
  const ChecklistBuildInput({
    required this.streamId,
    required this.local,
    required this.remote,
    required this.localRole,
    this.localDefaults = const {},
    this.remoteDefaults = const {},
  });

  final String streamId;
  final List<Candidate> local;
  final List<Candidate> remote;
  final IceRole localRole;
  final Map<int, Candidate> localDefaults;
  final Map<int, Candidate> remoteDefaults;
}

/// Строит один checklist: pairs, сортировка, pruning, default flags.
///
/// RFC 8445
/// [§6.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
Checklist buildChecklist(ChecklistBuildInput input) {
  var pairs = formCandidatePairs(local: input.local, remote: input.remote);
  pairs = orderPairsByPriority(pairs: pairs, localRole: input.localRole);
  pairs = pruneRedundantPairs(pairs);
  pairs = markDefaultPairs(
    pairs: pairs,
    localDefaults: input.localDefaults,
    remoteDefaults: input.remoteDefaults,
  );
  return Checklist(streamId: input.streamId, pairs: pairs);
}

/// Строит checklist set: pairs, limit, инициализация состояний пар.
///
/// RFC 8445
/// [§6.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.2):
/// формирование пар для каждого data stream, затем §6.1.2.5 limit и
/// §6.1.2.6 initial pair states.
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
/// Tests: `test/spec/rfc_6_1_2_2_forming_pairs_test.dart`.
ChecklistSet buildChecklistSet({
  required List<ChecklistStreamInput> streams,
  required IceRole localRole,
  ChecklistConfig config = const ChecklistConfig(),
}) {
  final checklists = <Checklist>[];
  for (final stream in streams) {
    checklists.add(
      buildChecklist(
        ChecklistBuildInput(
          streamId: stream.streamId,
          local: stream.local,
          remote: stream.remote,
          localRole: localRole,
          localDefaults: stream.localDefaults,
          remoteDefaults: stream.remoteDefaults,
        ),
      ),
    );
  }
  var set = ChecklistSet(checklists: checklists);
  set = enforcePairLimit(set: set, localRole: localRole, config: config);
  return initializePairStates(set: set, localRole: localRole);
}

/// Входные данные одного data stream при построении checklist set.
///
/// RFC 8445
/// [§6.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.2).
///
/// Spec: `docs/spec/sections/6_1_2_2_forming_pairs.md`.
final class ChecklistStreamInput {
  const ChecklistStreamInput({
    required this.streamId,
    required this.local,
    required this.remote,
    this.localDefaults = const {},
    this.remoteDefaults = const {},
  });

  final String streamId;
  final List<Candidate> local;
  final List<Candidate> remote;
  final Map<int, Candidate> localDefaults;
  final Map<int, Candidate> remoteDefaults;
}
