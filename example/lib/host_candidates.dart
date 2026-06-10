import 'package:ice/ice.dart';

/// Host-кандидаты для списка интерфейсов и порта (§5.1.1.1).
List<Candidate> buildHostCandidates({
  required List<String> hosts,
  required int port,
  required TransportProtocol protocol,
  int componentId = 1,
}) {
  if (_isLoopbackOnly(hosts)) {
    return _buildLoopbackCandidates(
      port: port,
      protocol: protocol,
      componentId: componentId,
    );
  }
  final gathered = gatherHostCandidates(
    HostGatherInput(
      hosts: hosts,
      componentIds: [componentId],
      basePort: port,
      protocol: protocol,
    ),
  );
  return assignGatheringFoundations(gathered, {});
}

bool _isLoopbackOnly(List<String> hosts) {
  for (final host in hosts) {
    if (!isLoopbackHost(host)) {
      return false;
    }
  }
  return hosts.isNotEmpty;
}

/// DEVIATION: loopback исключён из [gatherHostCandidates] (§5.1.1.1).
List<Candidate> _buildLoopbackCandidates({
  required int port,
  required TransportProtocol protocol,
  required int componentId,
}) {
  final address = TransportAddress(
    host: '127.0.0.1',
    port: port,
    protocol: protocol,
  );
  final priority = computeCandidatePriorityForType(
    type: CandidateType.host,
    localPreference: 65535,
    componentId: componentId,
  );
  return assignGatheringFoundations(
    [
      Candidate(
        address: address,
        type: CandidateType.host,
        priority: priority,
        foundation: Foundation.create('demo-host'),
        base: address,
        componentId: componentId,
      ),
    ],
    {},
  );
}
