import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §8.3 — Freeing Candidates

void main() {
  late Candidate selected;
  late Candidate unused;

  setUp(() {
    selected = testCandidate(
      host: '10.0.0.1',
      port: 5000,
      componentId: 1,
      priority: 300,
      foundation: 'sel',
    );
    unused = testCandidate(
      host: '10.0.0.2',
      port: 5000,
      componentId: 1,
      priority: 100,
      foundation: 'free',
    );
  });

  test('postCompleteGracePeriod is 3 seconds', () {
    expect(postCompleteGracePeriod, const Duration(seconds: 3));
  });

  test('canCeaseChecksOnCandidate after grace on non-selected', () {
    final pair = CandidatePair(local: selected, remote: unused);
    expect(
      canCeaseChecksOnCandidate(
        local: unused,
        selectedPair: pair,
        gracePeriodElapsed: true,
        checklistState: ChecklistState.completed,
      ),
      isTrue,
    );
    expect(
      canCeaseChecksOnCandidate(
        local: selected,
        selectedPair: pair,
        gracePeriodElapsed: true,
        checklistState: ChecklistState.completed,
      ),
      isFalse,
    );
  });

  test('canReleaseLocalCandidate when not used by active sessions', () {
    expect(
      canReleaseLocalCandidate(
        candidate: unused,
        selectedLocals: {selected},
        activeIceSessionCount: 1,
      ),
      isTrue,
    );
    expect(
      canReleaseLocalCandidate(
        candidate: selected,
        selectedLocals: {selected},
        activeIceSessionCount: 1,
      ),
      isFalse,
    );
  });

  test('candidatesEligibleForRelease skips srflx', () {
    final srflx = testCandidate(
      host: '203.0.113.1',
      port: 5000,
      componentId: 1,
      priority: 200,
      foundation: 's',
      type: CandidateType.serverReflexive,
    );

    final eligible = candidatesEligibleForRelease(
      CandidateReleaseEligibility(
        localCandidates: [unused, srflx],
        selectedLocals: {selected},
        activeIceSessionCount: 0,
        liteImplementation: false,
        allSessionsCompleted: true,
      ),
    );

    expect(eligible, [unused]);
  });

  group('scheduleCandidateRelease', () {
    test('cease checks after 3s grace when checklist Completed (§8.3.1)', () {
      final scheduler = CandidateReleaseScheduler();
      final t0 = DateTime.utc(2020, 1, 1);
      scheduleCandidateRelease(
        scheduler: scheduler,
        checklistState: ChecklistState.completed,
        now: t0,
      );

      final pair = CandidatePair(local: selected, remote: unused);
      final beforeGrace = tickCandidateRelease(
        CandidateReleaseTick(
          scheduler: scheduler,
          now: t0.add(const Duration(seconds: 2)),
          eligibility: CandidateReleaseEligibility(
            localCandidates: [selected, unused],
            selectedLocals: {selected},
            activeIceSessionCount: 0,
            liteImplementation: false,
            allSessionsCompleted: false,
          ),
          selectedPair: pair,
          checklistState: ChecklistState.completed,
        ),
      );
      expect(beforeGrace.ceaseChecks, isEmpty);

      final afterGrace = tickCandidateRelease(
        CandidateReleaseTick(
          scheduler: scheduler,
          now: t0.add(postCompleteGracePeriod),
          eligibility: CandidateReleaseEligibility(
            localCandidates: [selected, unused],
            selectedLocals: {selected},
            activeIceSessionCount: 1,
            liteImplementation: false,
            allSessionsCompleted: false,
          ),
          selectedPair: pair,
          checklistState: ChecklistState.completed,
        ),
      );
      expect(afterGrace.ceaseChecks, [unused]);
      expect(afterGrace.releasable, [unused]);
    });

    test('clears schedule when checklist leaves Completed', () {
      final scheduler = CandidateReleaseScheduler();
      final t0 = DateTime.utc(2020, 1, 1);
      scheduleCandidateRelease(
        scheduler: scheduler,
        checklistState: ChecklistState.completed,
        now: t0,
      );
      scheduleCandidateRelease(
        scheduler: scheduler,
        checklistState: ChecklistState.running,
        now: t0.add(postCompleteGracePeriod),
      );

      expect(
        scheduler.gracePeriodElapsed(t0.add(postCompleteGracePeriod)),
        isFalse,
      );
    });
  });

  group('CandidateSessionRegistry forking', () {
    test('candidate not released while used by another session (§8.3.1)', () {
      final registry = CandidateSessionRegistry()
        ..register(selected, 'session-a')
        ..register(selected, 'session-b');

      expect(registry.activeSessions(selected), 2);
      expect(
        canReleaseLocalCandidate(
          candidate: selected,
          selectedLocals: {selected},
          activeIceSessionCount: 1,
          sessionUses: registry,
        ),
        isFalse,
      );

      registry
        ..unregister(selected, 'session-a')
        ..unregister(selected, 'session-b');
      expect(
        canReleaseLocalCandidate(
          candidate: selected,
          selectedLocals: {selected},
          activeIceSessionCount: 1,
          sessionUses: registry,
        ),
        isTrue,
      );
    });
  });

  test('lite releases non-selected when all sessions completed', () {
    expect(
      canReleaseLiteCandidate(
        candidate: unused,
        selectedLocals: {selected},
        allSessionsCompleted: true,
      ),
      isTrue,
    );
    expect(
      canReleaseLiteCandidate(
        candidate: unused,
        selectedLocals: {selected},
        allSessionsCompleted: false,
      ),
      isFalse,
    );
  });
}
