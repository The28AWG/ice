import 'package:ice/ice.dart';
import 'package:test/test.dart';

// RFC 8445 §4 — Terminology compliance

void main() {
  group('Checklist vs ValidList', () {
    test('are distinct types without synonym aliases', () {
      expect(Checklist, isNot(same(ValidList)));
      expect(ChecklistSet, isNot(same(ValidListSet)));

      const checklist = Checklist(streamId: 's1', pairs: []);
      const valid = ValidList();

      expect(checklist, isA<Checklist>());
      expect(valid, isA<ValidList>());
      expect(checklist, isNot(isA<ValidList>()));
    });

    test(
      'Checklist carries stream state; ValidList carries nominated pairs',
      () {
        const checklist = Checklist(
          streamId: 's1',
          pairs: [],
          state: ChecklistState.running,
        );
        const valid = ValidList(pairs: []);

        expect(checklist.state, ChecklistState.running);
        expect(valid.pairs, isEmpty);
      },
    );
  });

  group('CandidatePair semantics', () {
    test('pair state and nominated flag are independent fields', () {
      const addr = TransportAddress(host: '10.0.0.1', port: 5000);
      final local = Candidate(
        address: addr,
        type: CandidateType.host,
        priority: 100,
        foundation: Foundation('l'),
        base: addr,
        componentId: 1,
      );
      final remote = Candidate(
        address: const TransportAddress(host: '10.0.0.2', port: 5000),
        type: CandidateType.host,
        priority: 90,
        foundation: Foundation('r'),
        base: const TransportAddress(host: '10.0.0.2', port: 5000),
        componentId: 1,
      );

      final checklistPair = CandidatePair(local: local, remote: remote);
      expect(checklistPair.state, PairState.frozen);
      expect(checklistPair.nominated, isFalse);

      final validPair = checklistPair.copyWith(
        state: PairState.succeeded,
        nominated: true,
      );
      expect(validPair.state, PairState.succeeded);
      expect(validPair.nominated, isTrue);
    });
  });

  group('Foundation type', () {
    test('Candidate uses Foundation value type not raw String', () {
      const addr = TransportAddress(host: '10.0.0.1', port: 5000);
      final candidate = Candidate(
        address: addr,
        type: CandidateType.host,
        priority: 100,
        foundation: Foundation('host1'),
        base: addr,
        componentId: 1,
      );

      expect(candidate.foundation, isA<Foundation>());
      expect(candidate.foundation.value, 'host1');
    });
  });

  group('public API exports', () {
    test('§4 core types are available from package:ice', () {
      void assertExported<T>() => expect(T, isNotNull);

      assertExported<TransportAddress>();
      assertExported<CandidateType>();
      assertExported<Candidate>();
      assertExported<CandidatePair>();
      assertExported<PairState>();
      assertExported<ChecklistState>();
      assertExported<IceSessionState>();
      assertExported<IceRole>();
      assertExported<IceImplementation>();
      assertExported<Foundation>();
      assertExported<Checklist>();
      assertExported<ValidList>();
    });
  });
}
