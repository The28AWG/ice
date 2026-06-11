import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6.1.4 — Scheduling Checks

void main() {
  group('TriggeredCheckQueue', () {
    test('FIFO pop order', () {
      final queue = TriggeredCheckQueue();
      final first = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 1,
          componentId: 1,
          priority: 100,
          foundation: 'a',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 1,
          componentId: 1,
          priority: 90,
          foundation: 'b',
        ),
      );
      final second = CandidatePair(
        local: testCandidate(
          host: '10.0.0.2',
          port: 2,
          componentId: 1,
          priority: 80,
          foundation: 'c',
        ),
        remote: testCandidate(
          host: '192.0.2.2',
          port: 2,
          componentId: 1,
          priority: 70,
          foundation: 'd',
        ),
      );

      queue
        ..enqueue(first)
        ..enqueue(second);

      expect(queue.pop(), first);
      expect(queue.pop(), second);
      expect(queue.pop(), isNull);
    });
  });

  group('pickNextScheduledCheck', () {
    test('prefers triggered queue over waiting pair', () {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: [
              testCandidate(
                host: '10.0.0.1',
                port: 5000,
                componentId: 1,
                priority: 300,
                foundation: 'l1',
              ),
            ],
            remote: [
              testCandidate(
                host: '192.0.2.1',
                port: 5000,
                componentId: 1,
                priority: 300,
                foundation: 'r1',
              ),
            ],
          ),
        ],
        localRole: IceRole.controlling,
      );
      final state = createCheckSchedulerState(set);
      final waiting = state.set.checklists.first.pairs.firstWhere(
        (p) => p.state == PairState.waiting,
      );
      final triggeredPair = CandidatePair(
        local: testCandidate(
          host: '10.0.0.2',
          port: 5001,
          componentId: 1,
          priority: 100,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.2',
          port: 5001,
          componentId: 1,
          priority: 100,
          foundation: 'r2',
        ),
        state: PairState.waiting,
      );
      state.triggeredQueues['s1']!.enqueue(triggeredPair);

      final scheduled = pickNextScheduledCheck(
        state: state,
        localRole: IceRole.controlling,
      );

      expect(scheduled?.pair.local.address.host, '10.0.0.2');
      expect(scheduled?.fromTriggeredQueue, isTrue);
      expect(waiting.state, PairState.waiting);
    });

    test(
      'advances to next Running checklist in same pick (§6.1.4.2 шаг 4)',
      () {
        final local1 = testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l1',
        );
        final remote1 = testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r1',
        );
        final local2 = testCandidate(
          host: '10.0.0.2',
          port: 5001,
          componentId: 1,
          priority: 200,
          foundation: 'l2',
        );
        final remote2 = testCandidate(
          host: '192.0.2.2',
          port: 5001,
          componentId: 1,
          priority: 200,
          foundation: 'r2',
        );
        final set = ChecklistSet(
          checklists: [
            Checklist(
              streamId: 's1',
              pairs: [
                CandidatePair(
                  local: local1,
                  remote: remote1,
                  state: PairState.succeeded,
                ),
              ],
            ),
            Checklist(
              streamId: 's2',
              pairs: [
                CandidatePair(
                  local: local2,
                  remote: remote2,
                  state: PairState.waiting,
                ),
              ],
            ),
          ],
        );
        final state = createCheckSchedulerState(set);

        final scheduled = pickNextScheduledCheck(
          state: state,
          localRole: IceRole.controlling,
        );

        expect(scheduled?.streamId, 's2');
        expect(scheduled?.pair.local.address.host, '10.0.0.2');
      },
    );

    test('round-robin rotates Running checklists (§6.1.4.2)', () {
      final local1 = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l1',
      );
      final remote1 = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r1',
      );
      final local2 = testCandidate(
        host: '10.0.0.2',
        port: 5001,
        componentId: 1,
        priority: 200,
        foundation: 'l2',
      );
      final remote2 = testCandidate(
        host: '192.0.2.2',
        port: 5001,
        componentId: 1,
        priority: 200,
        foundation: 'r2',
      );
      final set = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [
              CandidatePair(
                local: local1,
                remote: remote1,
                state: PairState.waiting,
              ),
            ],
          ),
          Checklist(
            streamId: 's2',
            pairs: [
              CandidatePair(
                local: local2,
                remote: remote2,
                state: PairState.waiting,
              ),
            ],
          ),
        ],
      );
      final state = createCheckSchedulerState(set);

      final first = pickNextScheduledCheck(
        state: state,
        localRole: IceRole.controlling,
      );
      final second = pickNextScheduledCheck(
        state: state,
        localRole: IceRole.controlling,
      );

      expect(first?.streamId, 's1');
      expect(second?.streamId, 's2');
    });

    test('picks waiting pair when triggered queue empty', () {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: [
              testCandidate(
                host: '10.0.0.1',
                port: 5000,
                componentId: 1,
                priority: 300,
                foundation: 'l',
              ),
            ],
            remote: [
              testCandidate(
                host: '192.0.2.1',
                port: 5000,
                componentId: 1,
                priority: 300,
                foundation: 'r',
              ),
            ],
          ),
        ],
        localRole: IceRole.controlling,
      );
      final state = createCheckSchedulerState(set);

      final scheduled = pickNextScheduledCheck(
        state: state,
        localRole: IceRole.controlling,
      );

      expect(scheduled, isNotNull);
      expect(scheduled!.fromTriggeredQueue, isFalse);
      expect(scheduled.pair.state, PairState.waiting);
    });
  });

  group('unfreezeEligibleFrozenInSet', () {
    test('unfreezes frozen pair in another checklist (§6.1.4.2 шаг 2)', () {
      final local1 = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l1',
      );
      final remote1 = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r1',
      );
      final local2 = testCandidate(
        host: '10.0.0.2',
        port: 5001,
        componentId: 1,
        priority: 200,
        foundation: 'l2',
      );
      final remote2 = testCandidate(
        host: '192.0.2.2',
        port: 5001,
        componentId: 1,
        priority: 200,
        foundation: 'r2',
      );
      final set = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [
              CandidatePair(
                local: local1,
                remote: remote1,
                state: PairState.waiting,
              ),
            ],
          ),
          Checklist(
            streamId: 's2',
            pairs: [
              CandidatePair(
                local: local2,
                remote: remote2,
                state: PairState.frozen,
              ),
            ],
          ),
        ],
      );

      final updated = unfreezeEligibleFrozenInSet(
        set: set,
        localRole: IceRole.controlling,
      );

      expect(updated.checklists[1].pairs.first.state, PairState.waiting);
    });
  });

  group('pickHighestWaitingPair', () {
    test('tie-break picks lowest component ID (§6.1.4.2 шаг 3)', () {
      final highComponent = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 2,
          priority: 100,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 2,
          priority: 100,
          foundation: 'r2',
        ),
        state: PairState.waiting,
      );
      final lowComponent = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5001,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5001,
          componentId: 1,
          priority: 100,
          foundation: 'r1',
        ),
        state: PairState.waiting,
      );
      final checklist = Checklist(
        streamId: 's1',
        pairs: [highComponent, lowComponent],
      );

      final picked = pickHighestWaitingPair(checklist, IceRole.controlling);

      expect(picked?.local.componentId, 1);
    });
  });

  group('performScheduledCheck', () {
    test('sends STUN and marks pair InProgress', () async {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: [
              testCandidate(
                host: '10.0.0.1',
                port: 5000,
                componentId: 1,
                priority: 300,
                foundation: 'l',
              ),
            ],
            remote: [
              testCandidate(
                host: '192.0.2.1',
                port: 5000,
                componentId: 1,
                priority: 300,
                foundation: 'r',
              ),
            ],
          ),
        ],
        localRole: IceRole.controlling,
      );
      final state = createCheckSchedulerState(set);
      final scheduled = pickInitialScheduledCheck(
        state: state,
        localRole: IceRole.controlling,
      );
      expect(scheduled, isNotNull);

      TransportAddress? from;
      TransportAddress? to;
      final checker = ConnectivityChecker(
        send: (request) async {
          from = request.from;
          to = request.to;
          expect(request.packet, isNotEmpty);
        },
      );

      await performScheduledCheck(
        state: state,
        scheduled: scheduled!,
        checker: checker,
        bindingRequest: ConnectivityBindingRequest(
          pair: scheduled.pair,
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'pass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
          tiebreaker: 1,
        ),
      );

      final pair = state.set.checklists.first.pairs.first;
      expect(pair.state, PairState.inProgress);
      expect(from?.host, '10.0.0.1');
      expect(to?.host, '192.0.2.1');
    });
  });
}
