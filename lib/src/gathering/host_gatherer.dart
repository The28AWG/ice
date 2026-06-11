import 'package:ice/src/gathering/candidate_priority.dart';
import 'package:ice/src/gathering/host_address_filter.dart';
import 'package:ice/src/gathering/host_gather_filter_policy.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_address.dart';
import 'package:ice/src/types/transport_protocol.dart';

/// Вход host gathering (§5.1.1.1).
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class HostGatherInput {
  const HostGatherInput({
    required this.hosts,
    required this.componentIds,
    this.basePort = 5000,
    this.rtcpMuxed = true,
    this.protocol = TransportProtocol.udp,
    this.hostFilter = const HostGatherFilterPolicy(),
  });

  final List<String> hosts;
  final List<int> componentIds;
  final int basePort;
  final bool rtcpMuxed;
  final TransportProtocol protocol;
  final HostGatherFilterPolicy hostFilter;
}

/// Собирает host candidates (§5.1.1.1).
///
/// RFC 8445
/// [§5.1.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.1).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
List<Candidate> gatherHostCandidates(HostGatherInput input) {
  final hosts = filterGatherableHosts(input.hosts, policy: input.hostFilter);
  final componentIds = _resolveComponentIds(input);

  var localPref = 65535;
  final candidates = <Candidate>[];
  for (final host in hosts) {
    for (final componentId in componentIds) {
      final address = TransportAddress(
        host: host,
        port: input.basePort + componentId - 1,
        protocol: input.protocol,
      );
      final priority = computeCandidatePriorityForType(
        type: CandidateType.host,
        localPreference: localPref,
        componentId: componentId,
      );
      candidates.add(
        Candidate(
          address: address,
          type: CandidateType.host,
          priority: priority,
          foundation: Foundation.create('pending'),
          base: address,
          componentId: componentId,
        ),
      );
      localPref--;
    }
  }
  return candidates;
}

List<int> _resolveComponentIds(HostGatherInput input) {
  final ids = <int>[];
  for (final id in input.componentIds) {
    ids.add(id);
  }
  if (!input.rtcpMuxed && !ids.contains(2)) {
    ids.add(2);
  }
  return ids;
}
