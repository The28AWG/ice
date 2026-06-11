/// Состояние candidate pair в checklist (§6.1.2.6).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§6.1.2.6](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.6).
///
/// Spec: `docs/spec/sections/6_1_2_6_pair_states.md`.
/// Tests: `test/spec/rfc_6_1_2_6_pair_states_test.dart`.
enum PairState { frozen, waiting, inProgress, succeeded, failed }
