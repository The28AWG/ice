import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6.1.1 — Determining Role

void main() {
  group('determineInitialRole', () {
    test('full + full: initiator controlling', () {
      expect(
        determineInitialRole(
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
        ),
        IceRole.controlling,
      );
      expect(
        determineInitialRole(
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: false,
        ),
        IceRole.controlled,
      );
    });

    test('full + lite: local controlling', () {
      expect(
        determineInitialRole(
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.lite,
          isInitiator: false,
        ),
        IceRole.controlling,
      );
    });

    test('lite + full: local controlled', () {
      expect(
        determineInitialRole(
          localImplementation: IceImplementation.lite,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
        ),
        IceRole.controlled,
      );
    });

    test('lite + lite: initiator controlling', () {
      expect(
        determineInitialRole(
          localImplementation: IceImplementation.lite,
          peerImplementation: IceImplementation.lite,
          isInitiator: true,
        ),
        IceRole.controlling,
      );
    });
  });

  group('mayRedetermineRoleOnRestart', () {
    test('false when nothing changed', () {
      expect(
        mayRedetermineRoleOnRestart(
          RoleRedeterminationContext(
            previousLocal: IceImplementation.full,
            newLocal: IceImplementation.full,
            peerImplementation: IceImplementation.full,
            previousRole: IceRole.controlling,
            roleConflictOccurred: false,
          ),
        ),
        isFalse,
      );
    });

    test('true on implementation change', () {
      expect(
        mayRedetermineRoleOnRestart(
          RoleRedeterminationContext(
            previousLocal: IceImplementation.lite,
            newLocal: IceImplementation.full,
            peerImplementation: IceImplementation.full,
            previousRole: IceRole.controlled,
            roleConflictOccurred: false,
          ),
        ),
        isTrue,
      );
    });
  });

  test('generateTiebreaker returns non-zero value', () {
    expect(generateTiebreaker(), isNonZero);
  });

  group('role switch recomputes pair priorities', () {
    test('resortChecklistSetForRole reorders pairs (§6.1.2.3)', () {
      final highLocal = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 500,
        foundation: 'l1',
      );
      final lowLocal = testCandidate(
        host: '10.0.0.2',
        port: 5000,
        componentId: 1,
        priority: 50,
        foundation: 'l2',
      );
      final lowRemote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 50,
        foundation: 'r1',
      );
      final highRemote = testCandidate(
        host: '192.0.2.2',
        port: 5000,
        componentId: 1,
        priority: 500,
        foundation: 'r2',
      );
      final set = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [
              CandidatePair(local: lowLocal, remote: highRemote),
              CandidatePair(local: highLocal, remote: lowRemote),
            ],
          ),
        ],
      );

      final asControlling = resortChecklistSetForRole(
        set: set,
        localRole: IceRole.controlling,
      );
      final asControlled = resortChecklistSetForRole(
        set: set,
        localRole: IceRole.controlled,
      );

      final controllingFirst =
          asControlling.checklists.first.pairs.first.local.address.host;
      final controlledFirst =
          asControlled.checklists.first.pairs.first.local.address.host;

      expect(controllingFirst, '10.0.0.1');
      expect(controlledFirst, '10.0.0.2');
      expect(controllingFirst, isNot(controlledFirst));
    });

    test('handleRoleConflictResponse resorts checklist (§7.2.5.1)', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 'l',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r',
      );
      final other = testCandidate(
        host: '10.0.0.2',
        port: 5000,
        componentId: 1,
        priority: 500,
        foundation: 'l2',
      );
      final pair = CandidatePair(
        local: local,
        remote: remote,
        state: PairState.inProgress,
      );
      final set = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [
              pair,
              CandidatePair(local: other, remote: remote),
            ],
          ),
        ],
      );
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: pair,
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List(12),
        requestPriority: 1000,
      );

      final outcome = handleRoleConflictResponse(
        pending: pending,
        checklistSet: set,
        localRole: IceRole.controlling,
      );

      expect(outcome.newRole, IceRole.controlled);
      expect(
        outcome.checklistSet.checklists.first.pairs.first.local.address.host,
        '10.0.0.2',
      );
    });
  });

  group('resolveRoleOnRestart', () {
    test('accepts peer-requested redetermination (§6.1.1 R6)', () {
      expect(
        resolveRoleOnRestart(
          RoleRestartInput(
            previousRole: IceRole.controlled,
            previousLocal: IceImplementation.full,
            newLocal: IceImplementation.full,
            peerImplementation: IceImplementation.full,
            isInitiator: false,
            roleConflictOccurred: false,
            peerRequestedRedetermination: true,
          ),
        ),
        IceRole.controlled,
      );
      expect(
        resolveRoleOnRestart(
          RoleRestartInput(
            previousRole: IceRole.controlling,
            previousLocal: IceImplementation.full,
            newLocal: IceImplementation.full,
            peerImplementation: IceImplementation.full,
            isInitiator: true,
            roleConflictOccurred: false,
            peerRequestedRedetermination: true,
          ),
        ),
        IceRole.controlling,
      );
    });

    test('preserves role when nothing changed', () {
      expect(
        resolveRoleOnRestart(
          RoleRestartInput(
            previousRole: IceRole.controlling,
            previousLocal: IceImplementation.full,
            newLocal: IceImplementation.full,
            peerImplementation: IceImplementation.full,
            isInitiator: true,
            roleConflictOccurred: false,
            peerRequestedRedetermination: false,
          ),
        ),
        IceRole.controlling,
      );
    });
  });
}
