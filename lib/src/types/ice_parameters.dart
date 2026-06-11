import 'package:ice/src/errors/ice_exception.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_mismatch.dart';

/// Параметры ICE для обмена между агентами (§5.3).
///
/// Кодирование в SDP и т.п. — ответственность ICE usage layer.
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§5.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.3).
///
/// Spec: `docs/spec/sections/5_3_candidate_exchange.md`.
/// Tests: `test/spec/rfc_5_3_candidate_exchange_test.dart`.
final class IceParameters {
  const IceParameters({
    required this.candidates,
    required this.implementation,
    required this.credentials,
    this.pacingTa,
    this.options = const {},
    this.iceMismatch,
  });

  final List<Candidate> candidates;
  final IceImplementation implementation;
  final IceCredentials credentials;
  final Duration? pacingTa;
  final Set<String> options;

  /// Boolean flag для peer при mismatch (§5.3, §5.4).
  ///
  /// Кодирование в signaling — ICE usage layer.
  final bool? iceMismatch;

  static const ice2Option = 'ice2';

  /// Проверяет параметры обмена (§5.3).
  void validate() {
    credentials.validate();
    for (final candidate in candidates) {
      final foundationLength = candidate.foundation.value.length;
      if (foundationLength == 0 || foundationLength > Foundation.maxLength) {
        throw InvalidIceParametersException(
          'Invalid foundation length: $foundationLength',
        );
      }
      if (candidate.componentId < 1 || candidate.componentId > 256) {
        throw InvalidIceParametersException(
          'Component ID must be 1..256, got ${candidate.componentId}',
        );
      }
    }
  }

  /// Peer объявил опцию ice2 (§5.3).
  bool get supportsIce2 => options.contains(ice2Option);

  /// Peer сообщил об ICE mismatch (§5.4).
  bool get peerReportsIceMismatch => iceMismatch == true;

  /// Копия с флагом mismatch для передачи peer (§5.3, §5.4).
  IceParameters withIceMismatchReported({bool reported = true}) =>
      IceParameters(
        candidates: candidates,
        implementation: implementation,
        credentials: credentials,
        pacingTa: pacingTa,
        options: options,
        iceMismatch: reported,
      );

  /// Mismatch info из параметров обмена (§5.4).
  IceMismatchInfo get mismatchInfo => peerReportsIceMismatch
      ? const IceMismatchInfo(detected: true)
      : iceMismatchAbsent;
}
