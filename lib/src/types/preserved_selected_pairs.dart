import 'package:ice/src/types/candidate_pair.dart';

/// Selected pairs, сохранённые на время ICE restart (§9, §12.1).
///
/// Ключ верхнего уровня — stream ID; внутренний — component ID.
///
/// RFC 8445
/// [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9),
/// [§12.1](https://datatracker.ietf.org/doc/html/rfc8445#section-12.1).
///
/// Spec: `docs/spec/sections/9_restart.md`.
/// Tests: `test/spec/rfc_9_restart_test.dart`.
typedef PreservedSelectedPairs = Map<String, Map<int, CandidatePair>>;
