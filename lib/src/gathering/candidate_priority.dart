import 'package:ice/src/errors/ice_exception.dart';
import 'package:ice/src/gathering/priority_config.dart';
import 'package:ice/src/types/candidate_type.dart';

/// Вычисление candidate priority (§5.1.2.1).
///
/// RFC 8445
/// [§5.1.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.2.1):
/// `priority = 2^24 * typePref + 2^8 * localPref + (256 - componentId)`.
///
/// Spec: `docs/spec/sections/5_1_2_1_priority_formula.md`.
/// Tests: `test/spec/rfc_5_1_2_1_priority_formula_test.dart`.
int computeCandidatePriority({
  required int typePreference,
  required int localPreference,
  required int componentId,
}) {
  TypePreferenceDefaults.validateTypePreference(typePreference);
  TypePreferenceDefaults.validateLocalPreference(localPreference);
  TypePreferenceDefaults.validateComponentId(componentId);

  final priority =
      (typePreference << 24) + (localPreference << 8) + (256 - componentId);

  if (priority < 1 || priority > 0x7FFFFFFF) {
    throw InvalidPriorityException(
      'Computed priority $priority is outside 1..(2^31-1)',
    );
  }
  return priority;
}

/// Priority с RECOMMENDED type preference (§5.1.2.2).
///
/// RFC 8445
/// [§5.1.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.2.2).
///
/// Tests: `test/spec/rfc_5_1_2_1_priority_formula_test.dart`.
int computeCandidatePriorityForType({
  required CandidateType type,
  required int localPreference,
  required int componentId,
  TypePreferenceDefaults defaults = TypePreferenceDefaults.recommended,
}) {
  defaults.validateOrdering();
  return computeCandidatePriority(
    typePreference: defaults.forType(type),
    localPreference: localPreference,
    componentId: componentId,
  );
}
