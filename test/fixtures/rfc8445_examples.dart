// ignore_for_file: camel_case_types, avoid_classes_with_only_static_members

import 'package:ice/ice.dart';

/// RFC 8445 §15.1 — IPv4 example topology and candidates.
abstract final class Example15_1Ipv4 {
  static const agentLHost = '10.0.1.1';
  static const agentRHost = '192.0.2.1';
  static const stunHost = '192.0.2.2';
  static const natPublicHost = '192.0.2.3';
  static const port = 5000;

  static const lPriv1 = TransportAddress(host: agentLHost, port: port);
  static const rPub1 = TransportAddress(host: agentRHost, port: port);
  static const stunPub1 = TransportAddress(host: stunHost, port: 3478);
  static const natPub1 = TransportAddress(host: natPublicHost, port: port);

  /// Host + srflx после gathering L (messages 1–4).
  static List<Candidate> localCandidatesL() => [
        _hostL(),
        _srflxL(),
      ];

  /// Host R; srflx ≡ host → redundant (messages 6–7).
  static List<Candidate> localCandidatesR() => [_hostR()];

  /// Candidate info от L к R (message 5).
  static List<Candidate> remoteCandidatesFromL() => [
        _hostL(),
        _srflxL(),
      ];

  /// Candidate info от R к L (message 8).
  static List<Candidate> remoteCandidatesFromR() => [_hostR()];

  /// Valid pair L2 после steps 10–13 (§15.1).
  static CandidatePair pairL2() =>
      CandidatePair(local: _srflxL(), remote: _hostR());

  /// Valid pair R2 после steps 14–17 (§15.1).
  static CandidatePair pairR2() =>
      CandidatePair(local: _hostR(), remote: _srflxL());

  /// Valid list L после step 13.
  static ValidList validListLAfterStep13() => ValidList(pairs: [pairL2()]);

  static Candidate _hostL() {
    final priority = computeCandidatePriorityForType(
      type: CandidateType.host,
      localPreference: 65535,
      componentId: 1,
    );
    return Candidate(
      address: lPriv1,
      type: CandidateType.host,
      priority: priority,
      foundation: Foundation.create('L-host'),
      base: lPriv1,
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
      foundation: Foundation.create('R-host'),
      base: rPub1,
      componentId: 1,
    );
  }

  static Candidate _srflxL() {
    final host = _hostL();
    final priority = computeCandidatePriorityForType(
      type: CandidateType.serverReflexive,
      localPreference: 65535,
      componentId: 1,
    );
    return Candidate(
      address: natPub1,
      type: CandidateType.serverReflexive,
      priority: priority,
      foundation: Foundation.create('L-srflx'),
      base: host.base,
      componentId: 1,
      relatedAddress: host.address,
    );
  }
}

/// Address-dependent filtering: R→L_PRIV dropped (§15.1 step 9).
bool isExample15_1CheckDropped(TransportAddress destination) =>
    destination.host == Example15_1Ipv4.agentLHost;
