import 'package:ice/ice.dart';

Candidate testCandidate({
  required String host,
  required int port,
  required int componentId,
  required int priority,
  required String foundation,
  CandidateType type = CandidateType.host,
  TransportAddress? base,
}) {
  final address = TransportAddress(host: host, port: port);
  return Candidate(
    address: address,
    type: type,
    priority: priority,
    foundation: Foundation(foundation),
    base: base ?? address,
    componentId: componentId,
  );
}
