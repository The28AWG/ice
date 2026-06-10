import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6.1.2.1 — Checklist State

void main() {
  group('computeChecklistState', () {
    test('Running initially', () {
      final checklist = buildChecklist(
        ChecklistBuildInput(
          streamId: 's1',
          local: [
            testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 100,
              foundation: 'l',
            ),
          ],
          remote: [
            testCandidate(
              host: '192.0.2.1',
              port: 5000,
              componentId: 1,
              priority: 90,
              foundation: 'r',
            ),
          ],
          localRole: IceRole.controlling,
        ),
      );

      expect(computeChecklistState(checklist), ChecklistState.running);
    });

    test('Running when Succeeded but not nominated', () {
      final pair = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r',
        ),
        state: PairState.succeeded,
      );
      final checklist = Checklist(streamId: 's1', pairs: [pair]);

      expect(computeChecklistState(checklist), ChecklistState.running);
    });

    test('Completed when all components nominated', () {
      final pair = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r',
        ),
        state: PairState.succeeded,
        nominated: true,
      );
      final checklist = Checklist(streamId: 's1', pairs: [pair]);

      expect(computeChecklistState(checklist), ChecklistState.completed);
    });

    test('Failed when all pairs for component failed', () {
      final pair = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r',
        ),
        state: PairState.failed,
      );
      final checklist = Checklist(streamId: 's1', pairs: [pair]);

      expect(computeChecklistState(checklist), ChecklistState.failed);
    });
  });
}
