import 'package:ice/ice.dart';
import 'package:ice_example/signaling_candidate_fields.dart';

/// JSON-кодек ICE-параметров для signaling (§5.3).

Map<String, Object?> encodeIceParameters(IceParameters params) => {
      'candidates': params.candidates.map(encodeSignalingCandidate).toList(),
      'implementation': params.implementation.name,
      'credentials': encodeSignalingCredentials(params.credentials),
      if (params.pacingTa != null)
        'pacingTaMs': params.pacingTa!.inMilliseconds,
      'options': params.options.toList(),
    };

IceParameters decodeIceParameters(Map<String, Object?> json) {
  final rawCandidates = json['candidates'];
  if (rawCandidates is! List<Object?>) {
    throw const FormatException('Missing candidates');
  }
  final candidates = <Candidate>[];
  for (final item in rawCandidates) {
    if (item is Map<String, Object?>) {
      candidates.add(decodeSignalingCandidate(item));
    }
  }
  final implName = json['implementation'];
  if (implName is! String) {
    throw const FormatException('Missing implementation');
  }
  final credsJson = json['credentials'];
  if (credsJson is! Map<String, Object?>) {
    throw const FormatException('Missing credentials');
  }
  final pacingMs = json['pacingTaMs'];
  return IceParameters(
    candidates: candidates,
    implementation: IceImplementation.values.byName(implName),
    credentials: decodeSignalingCredentials(credsJson),
    pacingTa: pacingMs is int ? Duration(milliseconds: pacingMs) : null,
    options: _decodeSignalingOptions(json['options']),
  );
}

Map<String, Object?> encodeSignalingCandidate(Candidate candidate) => {
      'host': candidate.address.host,
      'port': candidate.address.port,
      'protocol': candidate.address.protocol.name,
      'type': candidate.type.name,
      'priority': candidate.priority,
      'foundation': candidate.foundation.value,
      'componentId': candidate.componentId,
      'baseHost': candidate.base.host,
      'basePort': candidate.base.port,
      if (candidate.relatedAddress != null) ...{
        'relatedHost': candidate.relatedAddress!.host,
        'relatedPort': candidate.relatedAddress!.port,
      },
    };

Candidate decodeSignalingCandidate(Map<String, Object?> json) {
  final fields = parseSignalingCandidateFields(json);
  if (fields == null) {
    throw const FormatException('Invalid candidate');
  }
  return candidateFromSignalingFields(fields);
}

Map<String, Object?> encodeSignalingCredentials(IceCredentials creds) => {
      'usernameFragment': creds.usernameFragment,
      'password': creds.password,
    };

IceCredentials decodeSignalingCredentials(Map<String, Object?> json) {
  final ufrag = json['usernameFragment'];
  final password = json['password'];
  if (ufrag is! String || password is! String) {
    throw const FormatException('Invalid credentials');
  }
  return IceCredentials(usernameFragment: ufrag, password: password);
}

Set<String> _decodeSignalingOptions(Object? raw) {
  if (raw is! List<Object?>) {
    return const {};
  }
  final options = <String>{};
  for (final item in raw) {
    if (item is String) {
      options.add(item);
    }
  }
  return options;
}
