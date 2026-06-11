import 'package:ice/ice.dart';
import 'package:test/test.dart';

// RFC 8445 §5.1.2.1 — Recommended Formula

void main() {
  group('computeCandidatePriority', () {
    test('host with recommended preferences component 1', () {
      // typePref=126, localPref=65535, componentId=1
      // 126*2^24 + 65535*2^8 + 255 = 2130706431
      final priority = computeCandidatePriority(
        typePreference: 126,
        localPreference: 65535,
        componentId: 1,
      );

      expect(priority, 2130706431);
    });

    test('relay with zero type preference', () {
      final priority = computeCandidatePriorityForType(
        type: CandidateType.relayed,
        localPreference: 65535,
        componentId: 1,
      );

      expect(priority, 65535 * 256 + 255);
    });

    test('rejects invalid type preference', () {
      expect(
        () => computeCandidatePriority(
          typePreference: 127,
          localPreference: 0,
          componentId: 1,
        ),
        throwsA(isA<InvalidPriorityException>()),
      );
    });

    test('rejects invalid component id', () {
      expect(
        () => computeCandidatePriority(
          typePreference: 126,
          localPreference: 0,
          componentId: 0,
        ),
        throwsA(isA<InvalidPriorityException>()),
      );
    });

    test('max inputs stay within 1..(2^31-1) on Dart int', () {
      final priority = computeCandidatePriority(
        typePreference: 126,
        localPreference: 65535,
        componentId: 256,
      );

      expect(priority, greaterThanOrEqualTo(1));
      expect(priority, lessThanOrEqualTo(0x7FFFFFFF));
      expect(priority, 2130706176);
    });

    test('prflx priority exceeds srflx with recommended defaults', () {
      final prflx = computeCandidatePriorityForType(
        type: CandidateType.peerReflexive,
        localPreference: 65535,
        componentId: 1,
      );
      final srflx = computeCandidatePriorityForType(
        type: CandidateType.serverReflexive,
        localPreference: 65535,
        componentId: 1,
      );

      expect(prflx, greaterThan(srflx));
    });
  });

  group('TypePreferenceDefaults', () {
    test('recommended values match §5.1.2.2', () {
      const defaults = TypePreferenceDefaults.recommended;

      expect(defaults.host, 126);
      expect(defaults.peerReflexive, 110);
      expect(defaults.serverReflexive, 100);
      expect(defaults.relayed, 0);
      expect(defaults.peerReflexive, greaterThan(defaults.serverReflexive));
    });

    test('validateOrdering rejects prflx <= srflx in custom config', () {
      const invalid = TypePreferenceDefaults(
        peerReflexive: 90,
        serverReflexive: 100,
      );

      expect(
        () => invalid.validateOrdering(),
        throwsA(isA<InvalidPriorityException>()),
      );
      expect(
        () => computeCandidatePriorityForType(
          type: CandidateType.peerReflexive,
          localPreference: 0,
          componentId: 1,
          defaults: invalid,
        ),
        throwsA(isA<InvalidPriorityException>()),
      );
    });

    test('MUST validators are separate from RECOMMENDED defaults', () {
      expect(
        () => TypePreferenceDefaults.validateTypePreference(200),
        throwsA(isA<InvalidPriorityException>()),
      );
      expect(
        TypePreferenceDefaults.recommended.forType(CandidateType.host),
        126,
      );
    });
  });

  group('§6.1.2.3 separation', () {
    test('candidate and pair priority use different formulas', () {
      final candidatePriority = computeCandidatePriority(
        typePreference: 126,
        localPreference: 65535,
        componentId: 1,
      );
      final pairPriority = computePairPriority(
        controllingPriority: candidatePriority,
        controlledPriority: candidatePriority,
      );

      expect(pairPriority, isNot(equals(candidatePriority)));
      expect(pairPriority, greaterThan(candidatePriority));
    });
  });
}
