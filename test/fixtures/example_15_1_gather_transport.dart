// ignore_for_file: camel_case_types

import 'package:ice/ice.dart';

import 'rfc8445_examples.dart';

/// Simulated STUN для §15.1 gathering (messages 1–4, 6–7).
final class Example15_1GatherTransport implements GatherTransport {
  const Example15_1GatherTransport();

  @override
  Future<StunBindingGatherResult?> stunBinding(
    StunBindingGatherRequest request,
  ) async {
    if (request.localBase.host == Example15_1Ipv4.agentLHost) {
      return const StunBindingGatherResult(
        mappedAddress: Example15_1Ipv4.natPub1,
      );
    }
    if (request.localBase.host == Example15_1Ipv4.agentRHost) {
      return const StunBindingGatherResult(
        mappedAddress: Example15_1Ipv4.rPub1,
      );
    }
    return null;
  }

  @override
  Future<({TurnAllocateOutcome outcome, TurnAllocateGatherResult? result})>
      turnAllocate(TurnAllocateGatherRequest request) async =>
          (outcome: TurnAllocateOutcome.failed, result: null);
}
