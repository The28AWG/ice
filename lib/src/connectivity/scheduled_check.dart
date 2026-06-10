import 'package:ice/src/types/candidate_pair.dart';

/// Результат планировщика — какую пару проверить (§6.1.4).
final class ScheduledCheck {
  const ScheduledCheck({
    required this.streamId,
    required this.pair,
    required this.fromTriggeredQueue,
    this.nominate = false,
    this.triggeredByUseCandidate = false,
  });

  final String streamId;
  final CandidatePair pair;
  final bool fromTriggeredQueue;
  final bool nominate;
  final bool triggeredByUseCandidate;
}
