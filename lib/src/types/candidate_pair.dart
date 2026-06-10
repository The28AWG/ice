import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/pair_state.dart';

/// Пара local + remote кандидатов (§4).
///
/// RFC 8445 §4 — candidate pair for connectivity checks.
final class CandidatePair {
  const CandidatePair({
    required this.local,
    required this.remote,
    this.state = PairState.frozen,
    this.nominated = false,
    this.isDefault = false,
  });

  final Candidate local;
  final Candidate remote;
  final PairState state;
  final bool nominated;
  final bool isDefault;

  CandidatePair copyWith({
    Candidate? local,
    Candidate? remote,
    PairState? state,
    bool? nominated,
    bool? isDefault,
  }) =>
      CandidatePair(
        local: local ?? this.local,
        remote: remote ?? this.remote,
        state: state ?? this.state,
        nominated: nominated ?? this.nominated,
        isDefault: isDefault ?? this.isDefault,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CandidatePair &&
          local == other.local &&
          remote == other.remote &&
          state == other.state &&
          nominated == other.nominated &&
          isDefault == other.isDefault;

  @override
  int get hashCode =>
      Object.hash(local, remote, state, nominated, isDefault);
}
