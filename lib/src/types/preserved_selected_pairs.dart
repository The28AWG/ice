import 'package:ice/src/types/candidate_pair.dart';

/// Selected pairs, сохранённые на время restart (§9, §12.1).
typedef PreservedSelectedPairs = Map<String, Map<int, CandidatePair>>;
