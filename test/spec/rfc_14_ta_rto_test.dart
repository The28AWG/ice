import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §14 — Setting Ta and RTO

void main() {
  group('resolveTa', () {
    test('uses default 50ms when not proposed', () {
      expect(resolveTa(), defaultTa);
    });

    test('uses max of local and remote', () {
      expect(
        resolveTa(
          local: const Duration(milliseconds: 30),
          remote: const Duration(milliseconds: 80),
        ),
        const Duration(milliseconds: 80),
      );
    });
  });

  group('computeGatheringRto', () {
    test('minimum 500ms', () {
      expect(computeGatheringRto(defaultTa, 1), minRto);
    });

    test('scales with candidate count', () {
      expect(
        computeGatheringRto(defaultTa, 20),
        const Duration(milliseconds: 1000),
      );
    });
  });

  group('computeCheckRto', () {
    test('minimum 500ms when no active pairs', () {
      expect(
        computeCheckRto(
          ta: defaultTa,
          totalChecks: 10,
          numWaiting: 0,
          numInProgress: 0,
        ),
        minRto,
      );
    });

    test('scales with active checks', () {
      expect(
        computeCheckRto(
          ta: defaultTa,
          totalChecks: 10,
          numWaiting: 2,
          numInProgress: 1,
        ),
        const Duration(milliseconds: 1500),
      );
    });
  });

  group('ConnectivityRtoTracker', () {
    // RFC 8445 §14.3 — RTO varies per transaction
    test('per-transaction RTO reflects active pair count at register', () {
      final t0 = DateTime.utc(2020, 1, 1);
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
      final pair = CandidatePair(local: local, remote: remote);
      final pendingLow = PendingConnectivityCheck(
        streamId: 's1',
        pair: pair,
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List.fromList([
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
        ]),
        requestPriority: 1000,
      );
      final pendingHigh = PendingConnectivityCheck(
        streamId: 's1',
        pair: pair.copyWith(state: PairState.inProgress),
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List.fromList([
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
          13,
        ]),
        requestPriority: 1000,
      );

      final setLowActive = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [pair.copyWith(state: PairState.waiting)],
          ),
        ],
      );
      final setHighActive = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [
              pair.copyWith(state: PairState.waiting),
              pair.copyWith(state: PairState.inProgress),
              pair.copyWith(state: PairState.waiting),
            ],
          ),
        ],
      );

      final tracker = ConnectivityRtoTracker(ta: defaultTa, totalChecks: 10)
        ..register(pending: pendingLow, checklistSet: setLowActive, now: t0)
        ..register(pending: pendingHigh, checklistSet: setHighActive, now: t0);

      expect(
        tracker.collectExpired(t0.add(const Duration(milliseconds: 500))),
        [pendingLow],
      );
      expect(
        tracker.collectExpired(t0.add(const Duration(milliseconds: 1500))),
        [pendingHigh],
      );
    });
  });
}
