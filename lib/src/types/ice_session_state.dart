/// Состояние ICE-сессии агента (§6.1.3).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§6.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.3).
///
/// Spec: `docs/spec/sections/6_1_3_ice_state.md`.
/// Tests: `test/spec/rfc_6_1_3_ice_state_test.dart`.
enum IceSessionState { running, completed, failed }
