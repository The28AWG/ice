// ignore_for_file: camel_case_types, avoid_classes_with_only_static_members

import 'package:ice/ice.dart';

import 'rfc8445_examples.dart';

/// Тип сообщения в §15.1 call flow.
enum CallFlowMessageKind {
  stunBindingRequest,
  stunBindingResponse,
  candidateSignaling,
  droppedCheck,
  data,
}

/// Одна запись call flow (S=, D=, MA=, USE-CAND per RFC §15).
final class CallFlowTraceEntry {
  const CallFlowTraceEntry({
    required this.step,
    required this.kind,
    this.source,
    this.destination,
    this.mappedAddress,
    this.useCandidate = false,
  });

  final int step;
  final CallFlowMessageKind kind;
  final TransportAddress? source;
  final TransportAddress? destination;
  final TransportAddress? mappedAddress;
  final bool useCandidate;
}

/// Результат сравнения trace с эталоном §15.1.
final class CallFlowMismatch {
  const CallFlowMismatch({
    required this.index,
    required this.expected,
    this.actual,
    required this.reason,
  });

  final int index;
  final CallFlowTraceEntry expected;
  final CallFlowTraceEntry? actual;
  final String reason;
}

/// Эталонный call flow и matcher (RFC 8445 §15.1, Figure 8).
abstract final class Example15_1CallFlow {
  static List<CallFlowTraceEntry> gatheringFlow() => [
        _req(1, Example15_1Ipv4.lPriv1, Example15_1Ipv4.stunPub1),
        _req(2, Example15_1Ipv4.natPub1, Example15_1Ipv4.stunPub1),
        _res(3, Example15_1Ipv4.stunPub1, Example15_1Ipv4.natPub1,
            mapped: Example15_1Ipv4.natPub1),
        _res(4, Example15_1Ipv4.stunPub1, Example15_1Ipv4.lPriv1,
            mapped: Example15_1Ipv4.natPub1),
        const CallFlowTraceEntry(
          step: 5,
          kind: CallFlowMessageKind.candidateSignaling,
        ),
        _req(6, Example15_1Ipv4.rPub1, Example15_1Ipv4.stunPub1),
        _res(7, Example15_1Ipv4.stunPub1, Example15_1Ipv4.rPub1,
            mapped: Example15_1Ipv4.rPub1),
        const CallFlowTraceEntry(
          step: 8,
          kind: CallFlowMessageKind.candidateSignaling,
        ),
      ];

  static List<CallFlowTraceEntry> connectivityFlow() => [
        const CallFlowTraceEntry(
          step: 9,
          kind: CallFlowMessageKind.droppedCheck,
          source: Example15_1Ipv4.rPub1,
          destination: Example15_1Ipv4.lPriv1,
        ),
        _req(10, Example15_1Ipv4.lPriv1, Example15_1Ipv4.rPub1),
        _req(11, Example15_1Ipv4.natPub1, Example15_1Ipv4.rPub1),
        _res(12, Example15_1Ipv4.rPub1, Example15_1Ipv4.natPub1,
            mapped: Example15_1Ipv4.natPub1),
        _res(13, Example15_1Ipv4.rPub1, Example15_1Ipv4.lPriv1,
            mapped: Example15_1Ipv4.natPub1),
        _req(14, Example15_1Ipv4.rPub1, Example15_1Ipv4.natPub1),
        _req(15, Example15_1Ipv4.rPub1, Example15_1Ipv4.lPriv1),
        _res(16, Example15_1Ipv4.lPriv1, Example15_1Ipv4.rPub1,
            mapped: Example15_1Ipv4.rPub1),
        _res(17, Example15_1Ipv4.natPub1, Example15_1Ipv4.rPub1,
            mapped: Example15_1Ipv4.rPub1),
        _req(18, Example15_1Ipv4.lPriv1, Example15_1Ipv4.rPub1,
            useCandidate: true),
        _req(19, Example15_1Ipv4.natPub1, Example15_1Ipv4.rPub1,
            useCandidate: true),
        _res(20, Example15_1Ipv4.rPub1, Example15_1Ipv4.natPub1,
            mapped: Example15_1Ipv4.natPub1),
        _res(21, Example15_1Ipv4.rPub1, Example15_1Ipv4.lPriv1,
            mapped: Example15_1Ipv4.natPub1),
      ];

  static List<CallFlowTraceEntry> fullFlow() => [
        ...gatheringFlow(),
        ...connectivityFlow(),
      ];
}

CallFlowTraceEntry _req(
  int step,
  TransportAddress source,
  TransportAddress destination, {
  bool useCandidate = false,
}) =>
    CallFlowTraceEntry(
      step: step,
      kind: CallFlowMessageKind.stunBindingRequest,
      source: source,
      destination: destination,
      useCandidate: useCandidate,
    );

CallFlowTraceEntry _res(
  int step,
  TransportAddress source,
  TransportAddress destination, {
  required TransportAddress mapped,
}) =>
    CallFlowTraceEntry(
      step: step,
      kind: CallFlowMessageKind.stunBindingResponse,
      source: source,
      destination: destination,
      mappedAddress: mapped,
    );

/// Возвращает первое расхождение trace с эталоном (§15 prompt).
CallFlowMismatch? findFirstCallFlowMismatch({
  required List<CallFlowTraceEntry> expected,
  required List<CallFlowTraceEntry> actual,
}) {
  final limit = expected.length < actual.length ? expected.length : actual.length;
  for (var i = 0; i < limit; i++) {
    final reason = _mismatchReason(expected[i], actual[i]);
    if (reason != null) {
      return CallFlowMismatch(
        index: i,
        expected: expected[i],
        actual: actual[i],
        reason: reason,
      );
    }
  }
  if (expected.length != actual.length) {
    return CallFlowMismatch(
      index: limit,
      expected: limit < expected.length ? expected[limit] : expected.last,
      actual: limit < actual.length ? actual[limit] : null,
      reason: 'length ${actual.length} != expected ${expected.length}',
    );
  }
  return null;
}

bool callFlowTracesMatch({
  required List<CallFlowTraceEntry> expected,
  required List<CallFlowTraceEntry> actual,
}) =>
    findFirstCallFlowMismatch(expected: expected, actual: actual) == null;

String? _mismatchReason(CallFlowTraceEntry expected, CallFlowTraceEntry actual) {
  if (expected.step != actual.step) {
    return 'step ${actual.step} != ${expected.step}';
  }
  if (expected.kind != actual.kind) {
    return 'kind ${actual.kind} != ${expected.kind}';
  }
  if (expected.useCandidate != actual.useCandidate) {
    return 'useCandidate ${actual.useCandidate} != ${expected.useCandidate}';
  }
  if (!_addrEqual(expected.source, actual.source)) {
    return 'source mismatch';
  }
  if (!_addrEqual(expected.destination, actual.destination)) {
    return 'destination mismatch';
  }
  if (!_addrEqual(expected.mappedAddress, actual.mappedAddress)) {
    return 'mappedAddress mismatch';
  }
  return null;
}

bool _addrEqual(TransportAddress? a, TransportAddress? b) {
  if (a == null && b == null) {
    return true;
  }
  if (a == null || b == null) {
    return false;
  }
  return a.host == b.host && a.port == b.port;
}
