/// Тип ICE-кандидата: host, srflx, prflx или relay (§4, §5.1.1).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§5.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1).
///
/// Spec: `docs/spec/sections/4_terminology.md`.
/// Tests: `test/unit/rfc_4_terminology_types_test.dart`.
enum CandidateType { host, serverReflexive, peerReflexive, relayed }
