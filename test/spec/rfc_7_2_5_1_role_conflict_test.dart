import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §7.2.5.1 — Role Conflict

void main() {
  test(
    '487 switches controlling to controlled and enqueues triggered pair',
    () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r',
      );
      final pair = CandidatePair(
        local: local,
        remote: remote,
        state: PairState.inProgress,
      );
      final set = ChecklistSet(
        checklists: [
          Checklist(streamId: 's1', pairs: [pair]),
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
      expect(outcome.newTiebreaker, isNonZero);
      expect(outcome.triggeredPair.state, PairState.waiting);
      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.waiting,
      );
    },
  );

  test('reorders checklist pairs after role switch (§7.2.5.1)', () {
    final lowPriorityLocal = testCandidate(
      host: '10.0.0.1',
      port: 5000,
      componentId: 1,
      priority: 100,
      foundation: 'l1',
    );
    final highPriorityLocal = testCandidate(
      host: '10.0.0.2',
      port: 5000,
      componentId: 1,
      priority: 500,
      foundation: 'l2',
    );
    final remote = testCandidate(
      host: '192.0.2.1',
      port: 5000,
      componentId: 1,
      priority: 300,
      foundation: 'r',
    );
    final pair = CandidatePair(
      local: lowPriorityLocal,
      remote: remote,
      state: PairState.inProgress,
    );
    final other = CandidatePair(
      local: highPriorityLocal,
      remote: remote,
      state: PairState.waiting,
    );
    final set = ChecklistSet(
      checklists: [
        Checklist(streamId: 's1', pairs: [pair, other]),
      ],
    );
    final pending = PendingConnectivityCheck(
      streamId: 's1',
      pair: pair,
      requestSource: lowPriorityLocal.base,
      requestDestination: remote.address,
      transactionId: Uint8List(12),
      requestPriority: 1000,
    );

    final outcome = handleRoleConflictResponse(
      pending: pending,
      checklistSet: set,
      localRole: IceRole.controlling,
    );

    expect(
      outcome.checklistSet.checklists.first.pairs.first.local.address.host,
      '10.0.0.2',
    );
  });

  test('compareIceTiebreakers treats values as unsigned 64-bit', () {
    expect(compareIceTiebreakers(-1, 1), greaterThan(0));
    expect(compareIceTiebreakers(1, -1), lessThan(0));
  });

  group('detectServerRoleConflict (§7.3.1.1)', () {
    test('controlled vs controlled: larger tiebreaker becomes controlling', () {
      final result = detectServerRoleConflict(
        localRole: IceRole.controlled,
        localTiebreaker: 200,
        requestRole: IceRole.controlled,
        requestTiebreaker: 100,
      );

      expect(result.sendError487, isFalse);
      expect(result.newRole, IceRole.controlling);
      expect(result.newTiebreaker, isNonZero);
    });

    test('controlled vs controlled: smaller tiebreaker sends 487', () {
      final result = detectServerRoleConflict(
        localRole: IceRole.controlled,
        localTiebreaker: 50,
        requestRole: IceRole.controlled,
        requestTiebreaker: 100,
      );

      expect(result.sendError487, isTrue);
      expect(result.newRole, isNull);
    });

    test('mixed roles produce no conflict', () {
      final result = detectServerRoleConflict(
        localRole: IceRole.controlling,
        localTiebreaker: 1,
        requestRole: IceRole.controlled,
        requestTiebreaker: 2,
      );

      expect(result.sendError487, isFalse);
      expect(result.newRole, isNull);
    });
  });

  test('switchRoleAfterConflict toggles role', () {
    expect(switchRoleAfterConflict(IceRole.controlling), IceRole.controlled);
    expect(switchRoleAfterConflict(IceRole.controlled), IceRole.controlling);
  });
}
