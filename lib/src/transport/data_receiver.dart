import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/transport_address.dart';

/// Принимать ли datagram на локальном адресе (§12.2).
///
/// RFC 8445
/// [§12.2](https://datatracker.ietf.org/doc/html/rfc8445#section-12.2).
///
/// Spec: `docs/spec/sections/12_data_handling.md`.
/// Tests: `test/spec/rfc_12_data_handling_test.dart`.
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
