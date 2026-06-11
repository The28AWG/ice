import 'package:ice/src/nomination/nomination_controller.dart';
import 'package:ice/src/transport/selected_pair_query.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';

export 'package:ice/src/transport/selected_pair_query.dart';

/// Разрешает selected pair для component (data channel routing).
///
/// RFC 8445
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
CandidatePair? resolveSelectedPairForComponent(SelectedPairQuery query) {
  if (query.checklistState == ChecklistState.running) {
    return query.previousSelectedFromRestart;
  }
  if (query.checklistState == ChecklistState.completed) {
    return resolveSelectedPair(
      validList: query.validList,
      componentId: query.componentId,
      localRole: query.localRole,
      iceOptions: query.iceOptions,
    );
  }
  return null;
}

/// Проверяет, что все components stream имеют selected pair.
///
/// RFC 8445
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
bool hasSelectedPairsForAllComponents(StreamSelectedPairQuery query) {
  for (final componentId in query.componentIds) {
    final selected = resolveSelectedPairForComponent(
      SelectedPairQuery(
        validList: query.validList,
        componentId: componentId,
        checklistState: query.checklistState,
        localRole: query.localRole,
        iceOptions: query.iceOptions,
      ),
    );
    if (selected == null) {
      return false;
    }
  }
  return query.componentIds.isNotEmpty;
}
