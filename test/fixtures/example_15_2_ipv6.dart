// ignore_for_file: camel_case_types, avoid_classes_with_only_static_members

import 'package:ice/ice.dart';

/// RFC 8445 §15.2 — IPv6 example topology and candidates.
abstract final class Example15_2Ipv6 {
  static const agentLHost = '2001:db8::3';
  static const agentRHost = '2001:db8::5';
  static const stunHost = '2001:db8::9';
  static const port = 5000;

  static const lPub1 = TransportAddress(host: agentLHost, port: port);
  static const rPub1 = TransportAddress(host: agentRHost, port: port);
  static const stunPub1 = TransportAddress(host: stunHost, port: 3478);

  /// Host only; srflx ≡ host → redundant (messages 1–2, 4–5).
  static List<Candidate> localCandidatesL() => [_hostL()];

  static List<Candidate> localCandidatesR() => [_hostR()];

  static List<Candidate> remoteCandidatesFromL() => [_hostL()];

  static List<Candidate> remoteCandidatesFromR() => [_hostR()];

  /// Pair L1 (§15.2).
  static CandidatePair pairL1() =>
      CandidatePair(local: _hostL(), remote: _hostR());

  /// Pair R1 (§15.2).
  static CandidatePair pairR1() =>
      CandidatePair(local: _hostR(), remote: _hostL());

  /// Valid list L после steps 7–8.
  static ValidList validListLAfterStep8() => ValidList(pairs: [pairL1()]);

  static Candidate _hostL() {
    final priority = computeCandidatePriorityForType(
      type: CandidateType.host,
      localPreference: 65535,
      componentId: 1,
    );
    return Candidate(
      address: lPub1,
      type: CandidateType.host,
      priority: priority,
      foundation: Foundation.create('L6-host'),
      base: lPub1,
      componentId: 1,
    );
  }

  static Candidate _hostR() {
    final priority = computeCandidatePriorityForType(
      type: CandidateType.host,
      localPreference: 65535,
      componentId: 1,
    );
    return Candidate(
      address: rPub1,
      type: CandidateType.host,
      priority: priority,
      foundation: Foundation.create('R6-host'),
      base: rPub1,
      componentId: 1,
    );
  }
}
