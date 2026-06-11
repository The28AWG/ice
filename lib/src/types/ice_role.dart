/// Роль агента: controlling или controlled (§4, §6.1.1).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1).
///
/// Spec: `docs/spec/sections/6_1_1_role.md`.
/// Tests: `test/spec/rfc_6_1_1_role_test.dart`.
enum IceRole { controlling, controlled }
