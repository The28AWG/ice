import 'package:ice/src/gathering/host_address_filter.dart';
import 'package:ice/src/gathering/host_gather_filter_policy.dart';
import 'package:ice/src/gathering/lite_gather_build.dart';
import 'package:ice/src/gathering/rfc6724_local_pref.dart';
import 'package:ice/src/types/address_family.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_protocol.dart';

/// IP stack профиль lite host candidate.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
enum LiteIpStack {
  /// Только IPv4 host candidates.
  ipv4Only,

  /// Только IPv6 host candidates.
  ipv6Only,

  /// Dual-stack (IPv4 + IPv6).
  dual,
}

/// Вход lite gathering.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Spec: `docs/spec/sections/5_2_lite_gathering.md`.
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
final class LiteGatherInput {
  /// Создаёт параметры lite gathering.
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

  /// Host addresses для gathering.
  final List<String> hosts;

  /// Component IDs (RTP/RTCP).
  final List<int> componentIds;

  /// Port для host candidates.
  final int port;

  /// RTCP muxed (single port per component).
  final bool rtcpMuxed;

  /// IP stack profile.
  final LiteIpStack ipStack;

  /// Prefer IPv4 для default candidate в dual-stack.
  final bool preferIpv4Default;

  /// Transport protocol.
  final TransportProtocol protocol;

  /// Host address filter policy.
  final HostGatherFilterPolicy hostFilter;
}

/// Результат lite gathering.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
final class LiteGatherResult {
  /// Создаёт результат lite gathering.
  const LiteGatherResult({
    required this.candidates,
    required this.defaultCandidates,
  });

  /// Все lite host candidates.
  final List<Candidate> candidates;

  /// Default candidate per component ID.
  final Map<int, Candidate> defaultCandidates;
}

/// Назначает foundation: разный per IP, одинаковый для одного IP.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Spec: `docs/spec/sections/5_2_lite_gathering.md`.
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
Map<String, Foundation> assignLiteFoundations(List<String> hosts) {
  final foundations = <String, Foundation>{};
  var index = 0;
  for (final host in hosts) {
    foundations[host] = Foundation.create('lite:$index');
    index++;
  }
  return foundations;
}

/// Выбирает не более одного host на IP family.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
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

/// localPref для lite host candidate (RFC 6724 precedence).
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2)
/// (R6/R7).
///
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
int liteLocalPreferenceForHost(String host, LiteIpStack stack) {
  if (stack == LiteIpStack.ipv4Only) {
    return 65535;
  }
  return computeRfc6724LocalPreference(host);
}

/// Собирает host candidates для lite ICE agent.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Spec: `docs/spec/sections/5_2_lite_gathering.md`.
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
///
/// ```dart
/// final result = gatherLiteCandidates(LiteGatherInput(
///   hosts: ['192.0.2.1', '2001:db8::1'],
///   componentIds: [1],
///   ipStack: LiteIpStack.dual,
/// ));
/// ```
LiteGatherResult gatherLiteCandidates(LiteGatherInput input) {
  final filtered = filterGatherableHosts(input.hosts, policy: input.hostFilter);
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

/// Выбирает default candidate per component.
///
/// RFC 8445
/// [§5.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.2).
///
/// Tests: `test/spec/rfc_5_2_lite_gathering_test.dart`.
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
      final isIpv4 =
          addressFamily(candidate.address.host) == AddressFamily.ipv4;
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
