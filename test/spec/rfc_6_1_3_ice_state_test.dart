import 'package:ice/ice.dart';
import 'package:test/test.dart';

// RFC 8445 §6.1.3 — ICE State

void main() {
  group('computeIceSessionState', () {
    test('Running when mixed checklist states', () {
      final set = ChecklistSet(
        checklists: [
          const Checklist(
            streamId: 'a',
            pairs: [],
            state: ChecklistState.running,
          ),
          const Checklist(
            streamId: 'b',
            pairs: [],
            state: ChecklistState.completed,
          ),
        ],
      );

      expect(computeIceSessionState(set), IceSessionState.running);
    });

    test('Completed when all checklists completed', () {
      final set = ChecklistSet(
        checklists: [
          const Checklist(
            streamId: 'a',
            pairs: [],
            state: ChecklistState.completed,
          ),
          const Checklist(
            streamId: 'b',
            pairs: [],
            state: ChecklistState.completed,
          ),
        ],
      );

      expect(computeIceSessionState(set), IceSessionState.completed);
    });

    test('failOnAnyChecklistFailed when one checklist failed (§8.1.2 R13)', () {
      final set = ChecklistSet(
        checklists: [
          const Checklist(
            streamId: 'a',
            pairs: [],
            state: ChecklistState.failed,
          ),
          const Checklist(
            streamId: 'b',
            pairs: [],
            state: ChecklistState.running,
          ),
        ],
      );

      expect(
        computeIceSessionState(
          set,
          failurePolicy: IceSessionFailurePolicy.failOnAnyChecklistFailed,
        ),
        IceSessionState.failed,
      );
      expect(computeIceSessionState(set), IceSessionState.running);
    });

    test('Failed when all checklists failed', () {
      final set = ChecklistSet(
        checklists: [
          const Checklist(
            streamId: 'a',
            pairs: [],
            state: ChecklistState.failed,
          ),
        ],
      );

      expect(computeIceSessionState(set), IceSessionState.failed);
    });
  });
}
