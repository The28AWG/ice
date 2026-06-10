// ignore_for_file: camel_case_types

import 'package:ice/ice.dart';

import 'example_15_2_ipv6.dart';

/// Simulated STUN для §15.2 gathering (messages 1–2, 4–5).
///
/// Без NAT: mapped address ≡ host.
final class Example15_2GatherTransport implements GatherTransport {
  const Example15_2GatherTransport();

  @override
  Future<StunBindingGatherResult?> stunBinding(
    StunBindingGatherRequest request,
  ) async {
    if (request.localBase.host == Example15_2Ipv6.agentLHost) {
      return const StunBindingGatherResult(
        mappedAddress: Example15_2Ipv6.lPub1,
      );
    }
    if (request.localBase.host == Example15_2Ipv6.agentRHost) {
      return const StunBindingGatherResult(
        mappedAddress: Example15_2Ipv6.rPub1,
      );
    }
    return null;
  }

  @override
  Future<({TurnAllocateOutcome outcome, TurnAllocateGatherResult? result})>
      turnAllocate(TurnAllocateGatherRequest request) async =>
          (outcome: TurnAllocateOutcome.failed, result: null);
}
