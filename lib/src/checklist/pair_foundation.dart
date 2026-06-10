import 'package:ice/src/types/candidate_pair.dart';

/// Foundation пары = local + remote foundation (§6.1.2.6).
String computePairFoundation(CandidatePair pair) =>
    '${pair.local.foundation.value}:${pair.remote.foundation.value}';
