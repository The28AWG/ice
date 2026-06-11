import 'package:ice/src/errors/ice_exception.dart';
import 'package:ice/src/types/candidate_type.dart';

/// RECOMMENDED type preference values (§5.1.2.2).
///
/// RFC 8445
/// [§5.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.2.2).
///
/// Spec: `docs/spec/sections/5_1_2_1_priority_formula.md`.
/// Tests: `test/spec/rfc_5_1_2_1_priority_formula_test.dart`.
final class TypePreferenceDefaults {
  const TypePreferenceDefaults({
    this.host = 126,
    this.peerReflexive = 110,
    this.serverReflexive = 100,
    this.relayed = 0,
  });

  final int host;
  final int peerReflexive;
  final int serverReflexive;
  final int relayed;

  static const recommended = TypePreferenceDefaults();

  /// Type preference для типа кандидата (§5.1.2.2).
  int forType(CandidateType type) => switch (type) {
    CandidateType.host => host,
    CandidateType.peerReflexive => peerReflexive,
    CandidateType.serverReflexive => serverReflexive,
    CandidateType.relayed => relayed,
  };

  /// MUST §5.1.2.1: prflx typePref > srflx typePref (работает в release).
  void validateOrdering() {
    if (peerReflexive <= serverReflexive) {
      throw InvalidPriorityException(
        'Peer-reflexive type preference ($peerReflexive) must be greater '
        'than server-reflexive ($serverReflexive)',
      );
    }
  }

  /// Проверяет MUST §5.1.2.1 для type preference.
  static void validateTypePreference(int typePreference) {
    if (typePreference < 0 || typePreference > 126) {
      throw InvalidPriorityException(
        'Type preference must be 0..126, got $typePreference',
      );
    }
  }

  /// Проверяет MUST §5.1.2.1 для local preference.
  static void validateLocalPreference(int localPreference) {
    if (localPreference < 0 || localPreference > 65535) {
      throw InvalidPriorityException(
        'Local preference must be 0..65535, got $localPreference',
      );
    }
  }

  /// Проверяет MUST §5.1.2.1 для component ID.
  static void validateComponentId(int componentId) {
    if (componentId < 1 || componentId > 256) {
      throw InvalidPriorityException(
        'Component ID must be 1..256, got $componentId',
      );
    }
  }
}
