import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/foundation.dart';

/// Вычисляет foundation для peer-reflexive кандидата.
///
/// RFC 8445
/// [§5.1.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.3).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
Foundation computePeerReflexiveFoundation(Candidate baseCandidate) =>
    Foundation.create(
      'prflx:${baseCandidate.base.host}:${baseCandidate.base.protocol.name}',
    );
