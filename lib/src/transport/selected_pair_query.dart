import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_role.dart';

/// Запрос selected pair для component (§12.1).
final class SelectedPairQuery {
  const SelectedPairQuery({
    required this.validList,
    required this.componentId,
    required this.checklistState,
    required this.localRole,
    required this.iceOptions,
    this.previousSelectedFromRestart,
  });

  final ValidList validList;
  final int componentId;
  final ChecklistState checklistState;
  final IceRole localRole;
  final Set<String> iceOptions;
  final CandidatePair? previousSelectedFromRestart;
}

/// Запрос selected pairs для всех components stream (§12.1).
final class StreamSelectedPairQuery {
  const StreamSelectedPairQuery({
    required this.validList,
    required this.componentIds,
    required this.checklistState,
    required this.localRole,
    required this.iceOptions,
  });

  final ValidList validList;
  final Set<int> componentIds;
  final ChecklistState checklistState;
  final IceRole localRole;
  final Set<String> iceOptions;
}
