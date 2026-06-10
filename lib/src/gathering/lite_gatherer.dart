import 'package:ice/src/gathering/host_address_filter.dart';
import 'package:ice/src/gathering/host_gather_filter_policy.dart';
import 'package:ice/src/gathering/lite_gather_build.dart';
import 'package:ice/src/gathering/rfc6724_local_pref.dart';
import 'package:ice/src/types/address_family.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_protocol.dart';

/// IP stack профиль lite-хоста (§5.2).
enum LiteIpStack {
  ipv4Only,
  ipv6Only,
  dual,
}

/// Вход lite gathering (§5.2).
final class LiteGatherInput {
  const LiteGatherInput({
    required this.hosts,
    required this.componentIds,
    this.port = 5000,
    this.rtcpMuxed = true,
    this.ipStack = LiteIpStack.ipv4Only,
    this.preferIpv4Default = true,
    this.protocol = TransportProtocol.udp,
    this.hostFilter = const HostGatherFilterPolicy(),
  });

  final List<String> hosts;
  final List<int> componentIds;
  final int port;
  final bool rtcpMuxed;
  final LiteIpStack ipStack;
  final bool preferIpv4Default;
  final TransportProtocol protocol;
  final HostGatherFilterPolicy hostFilter;
}

/// Результат lite gathering (§5.2).
final class LiteGatherResult {
  const LiteGatherResult({
    required this.candidates,
    required this.defaultCandidates,
  });

  final List<Candidate> candidates;
  final Map<int, Candidate> defaultCandidates;
}

/// Назначает foundation: разный per IP, одинаковый для одного IP (§5.2).
Map<String, Foundation> assignLiteFoundations(List<String> hosts) {
  final foundations = <String, Foundation>{};
  var index = 0;
  for (final host in hosts) {
    foundations[host] = Foundation.create('lite:$index');
    index++;
  }
  return foundations;
}

/// Не более одного host на IP family (§5.2).
List<String> selectLiteHostsPerFamily(List<String> hosts) {
  String? ipv4;
  String? ipv6;
  for (final host in hosts) {
    if (addressFamily(host) == AddressFamily.ipv4) {
      ipv4 ??= host;
    } else {
      ipv6 ??= host;
    }
  }
  final selected = <String>[];
  if (ipv4 != null) {
    selected.add(ipv4);
  }
  if (ipv6 != null) {
    selected.add(ipv6);
  }
  return selected;
}

/// localPref для lite host (§5.2 R6/R7).
int liteLocalPreferenceForHost(String host, LiteIpStack stack) {
  if (stack == LiteIpStack.ipv4Only) {
    return 65535;
  }
  return computeRfc6724LocalPreference(host);
}

/// Собирает host candidates для lite (§5.2).
LiteGatherResult gatherLiteCandidates(LiteGatherInput input) {
  final filtered = filterGatherableHosts(
    input.hosts,
    policy: input.hostFilter,
  );
  final selected = selectLiteHostsPerFamily(filtered);
  final foundations = assignLiteFoundations(selected);

  final componentIds = resolveLiteComponentIds(input);
  final candidates = buildLiteHostCandidates(
    input: input,
    selectedHosts: selected,
    foundations: foundations,
    componentIds: componentIds,
  );

  final defaults = <int, Candidate>{};
  for (final componentId in componentIds) {
    final pick = selectLiteDefaultCandidate(
      candidates: candidates,
      componentId: componentId,
      ipStack: input.ipStack,
      preferIpv4: input.preferIpv4Default,
    );
    if (pick != null) {
      defaults[componentId] = pick;
    }
  }

  return LiteGatherResult(candidates: candidates, defaultCandidates: defaults);
}

/// Default candidate per component (§5.2).
Candidate? selectLiteDefaultCandidate({
  required List<Candidate> candidates,
  required int componentId,
  required LiteIpStack ipStack,
  required bool preferIpv4,
}) {
  final forComponent = <Candidate>[];
  for (final candidate in candidates) {
    if (candidate.componentId == componentId) {
      forComponent.add(candidate);
    }
  }
  if (forComponent.isEmpty) {
    return null;
  }
  if (forComponent.length == 1) {
    return forComponent.first;
  }

  if (ipStack == LiteIpStack.dual) {
    for (final candidate in forComponent) {
      final isIpv4 = addressFamily(candidate.address.host) == AddressFamily.ipv4;
      if (preferIpv4 && isIpv4) {
        return candidate;
      }
      if (!preferIpv4 && !isIpv4) {
        return candidate;
      }
    }
  }

  return forComponent.first;
}
