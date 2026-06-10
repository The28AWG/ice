import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/foundation.dart';

/// Вычисляет foundation для peer-reflexive кандидата (§5.1.1.3).
Foundation computePeerReflexiveFoundation(Candidate baseCandidate) =>
    Foundation.create(
      'prflx:${baseCandidate.base.host}:${baseCandidate.base.protocol.name}',
    );
