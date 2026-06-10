import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/transport_address.dart';

/// Принимать ли datagram на локальном адресе (§12.2).
bool shouldAcceptIncomingDatagram({
  required TransportAddress destination,
  required List<Candidate> localCandidates,
}) {
  for (final candidate in localCandidates) {
    if (candidate.address == destination || candidate.base == destination) {
      return true;
    }
  }
  return false;
}
