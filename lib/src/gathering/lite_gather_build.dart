import 'package:ice/src/gathering/candidate_priority.dart';
import 'package:ice/src/gathering/lite_gatherer.dart';
import 'package:ice/src/gathering/priority_config.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_address.dart';

/// Разворачивает component IDs с учётом rtcp-mux (§5.2).
List<int> resolveLiteComponentIds(LiteGatherInput input) {
  final componentIds = <int>[];
  for (final id in input.componentIds) {
    componentIds.add(id);
  }
  if (!input.rtcpMuxed && !componentIds.contains(2)) {
    componentIds.add(2);
  }
  return componentIds;
}

/// Host candidates для выбранных lite-хостов (§5.2).
List<Candidate> buildLiteHostCandidates({
  required LiteGatherInput input,
  required List<String> selectedHosts,
  required Map<String, Foundation> foundations,
  required List<int> componentIds,
}) {
  final candidates = <Candidate>[];
  for (final host in selectedHosts) {
    var localPref = liteLocalPreferenceForHost(host, input.ipStack);
    final foundation = foundations[host]!;
    for (final componentId in componentIds) {
      final address = TransportAddress(
        host: host,
        port: input.port + componentId - 1,
        protocol: input.protocol,
      );
      final priority = computeCandidatePriorityForType(
        type: CandidateType.host,
        localPreference: localPref,
        componentId: componentId,
        defaults: const TypePreferenceDefaults(host: 126),
      );
      candidates.add(
        Candidate(
          address: address,
          type: CandidateType.host,
          priority: priority,
          foundation: foundation,
          base: address,
          componentId: componentId,
        ),
      );
      localPref--;
    }
  }
  return candidates;
}
