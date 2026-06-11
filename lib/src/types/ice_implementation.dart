/// Профиль реализации ICE-агента: full или lite (§4, §5.2).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Spec: `docs/spec/sections/4_terminology.md`.
/// Tests: `test/spec/rfc_6_2_lite_processing_test.dart`.
enum IceImplementation { full, lite }
