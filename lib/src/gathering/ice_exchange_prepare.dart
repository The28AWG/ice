import 'package:ice/src/gathering/ice_exchange_prepare_options.dart';
import 'package:ice/src/gathering/lite_gatherer.dart';
import 'package:ice/src/gathering/redundant_candidates.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_parameters.dart';

export 'package:ice/src/gathering/ice_exchange_prepare_options.dart';

/// Готовит локальные параметры для candidate exchange (§5.1.3, §5.3).
IceParameters prepareLocalIceParametersForExchange(
  IceExchangePrepareOptions input,
) {
  final candidates = input.eliminateRedundant
      ? eliminateRedundantCandidates(input.gathered)
      : List.of(input.gathered);
  return IceParameters(
    candidates: candidates,
    implementation: input.implementation,
    credentials: input.credentials,
    pacingTa: input.pacingTa,
    options: input.options,
    iceMismatch: input.iceMismatch,
  );
}

/// Результат lite gather + exchange prep (§5.2, §5.3).
final class LiteExchangePrepareResult {
  const LiteExchangePrepareResult({
    required this.parameters,
    required this.defaultCandidates,
  });

  final IceParameters parameters;
  final Map<int, Candidate> defaultCandidates;
}

/// Lite gather + exchange prep (§5.2, §5.3).
final class LiteExchangePrepare {
  const LiteExchangePrepare({
    required this.gatherInput,
    required this.credentials,
    this.pacingTa,
    this.options = const {},
    this.iceMismatch,
  });

  final LiteGatherInput gatherInput;
  final IceCredentials credentials;
  final Duration? pacingTa;
  final Set<String> options;
  final bool? iceMismatch;
}

/// Lite: gather → `IceParameters` для signaling (§5.2, §5.3).
LiteExchangePrepareResult prepareLiteIceParametersForExchange(
  LiteExchangePrepare input,
) {
  final gathered = gatherLiteCandidates(input.gatherInput);
  return LiteExchangePrepareResult(
    parameters: prepareLocalIceParametersForExchange(
      IceExchangePrepareOptions(
        gathered: gathered.candidates,
        implementation: IceImplementation.lite,
        credentials: input.credentials,
        pacingTa: input.pacingTa,
        options: input.options,
        iceMismatch: input.iceMismatch,
      ),
    ),
    defaultCandidates: gathered.defaultCandidates,
  );
}
