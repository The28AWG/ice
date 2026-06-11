import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';

/// Checklist для одного data stream (§4, §6.1.2).
final class Checklist {
  const Checklist({
    required this.streamId,
    required this.pairs,
    this.state = ChecklistState.running,
  });

  final String streamId;
  final List<CandidatePair> pairs;
  final ChecklistState state;

  /// Копия с переопределёнными полями.
  Checklist copyWith({
    String? streamId,
    List<CandidatePair>? pairs,
    ChecklistState? state,
  }) => Checklist(
    streamId: streamId ?? this.streamId,
    pairs: pairs ?? this.pairs,
    state: state ?? this.state,
  );
}
