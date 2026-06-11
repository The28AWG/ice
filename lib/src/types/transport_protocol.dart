/// Транспортный протокол кандидата (§4, §5.3).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§5.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.3).
///
/// Spec: `docs/spec/sections/4_terminology.md`.
/// Tests: `test/unit/rfc_4_terminology_types_test.dart`.
enum TransportProtocol { udp, tcp }
