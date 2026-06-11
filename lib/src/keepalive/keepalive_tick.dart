import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/gathering/gather_keepalive.dart';
import 'package:ice/src/keepalive/candidate_binding_refresh.dart';
import 'package:ice/src/keepalive/candidate_keepalive.dart';
import 'package:ice/src/keepalive/keepalive_config.dart';
import 'package:ice/src/keepalive/keepalive_manager.dart';
import 'package:ice/src/keepalive/stun_keepalive.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_session_state.dart';
import 'package:ice/src/types/transport_address.dart';

/// Результат periodic keepalive tick.
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
final class KeepaliveTickResult {
  const KeepaliveTickResult({required this.paths});

  final List<KeepaliveSendPath> paths;
}

/// Извлекает nominated pairs из valid lists.
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11)
/// (R5).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
List<CandidatePair> extractNominatedPairs(ValidListSet validListSet) {
  final pairs = <CandidatePair>[];
  for (final list in validListSet.lists.values) {
    for (final pair in list.pairs) {
      if (pair.nominated) {
        pairs.add(pair);
      }
    }
  }
  return pairs;
}

/// Вход keepalive tick.
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
final class KeepaliveTickInput {
  const KeepaliveTickInput({
    required this.manager,
    required this.candidatePairs,
    required this.sessionState,
    required this.now,
    this.selectedPairs = const [],
  });

  final KeepaliveManager manager;
  final List<CandidatePair> candidatePairs;
  final IceSessionState sessionState;
  final DateTime now;
  final List<CandidatePair> selectedPairs;
}

/// Вход candidate binding refresh tick.
///
/// [turnCredentials] / [turnLifetimeSeconds] — только для
/// [runCandidateBindingRefreshTick].
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4),
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11)
/// (R10).
final class CandidateBindingRefreshInput {
  const CandidateBindingRefreshInput({
    required this.state,
    required this.targets,
    required this.now,
    required this.sessionState,
    this.refreshInterval = KeepaliveConfig.defaultTr,
    this.turnCredentials = const {},
    this.turnLifetimeSeconds,
  });

  final CandidateBindingTickState state;
  final List<GatherKeepaliveTarget> targets;
  final DateTime now;
  final IceSessionState sessionState;
  final Duration refreshInterval;
  final Map<TransportAddress, TurnServerCredentials> turnCredentials;
  final int? turnLifetimeSeconds;
}

/// Выполняет один keepalive tick без Timer.
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
KeepaliveTickResult runKeepaliveTick(KeepaliveTickInput input) {
  input.manager.setSessionState(input.sessionState);
  if (input.selectedPairs.isNotEmpty) {
    input.manager.updateSelectedPairs(input.selectedPairs);
  }

  final due = input.manager.collectDueKeepalives(
    candidatePairs: input.candidatePairs,
    now: input.now,
  );
  for (final path in due) {
    input.manager.onPacketSent(path.pair, input.now);
  }
  return KeepaliveTickResult(paths: due);
}

/// Keepalive tick для [IceAgentState].
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
///
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
KeepaliveTickResult tickAgentKeepalives({
  required KeepaliveManager manager,
  required IceAgentState state,
  required DateTime now,
}) {
  final nominated = extractNominatedPairs(state.validListSet);
  final pairs = nominated.isNotEmpty
      ? nominated
      : _validPairs(state.validListSet);

  return runKeepaliveTick(
    KeepaliveTickInput(
      manager: manager,
      candidatePairs: pairs,
      sessionState: state.sessionState,
      now: now,
      selectedPairs: nominated,
    ),
  );
}

List<CandidatePair> _validPairs(ValidListSet validListSet) {
  final pairs = <CandidatePair>[];
  for (final list in validListSet.lists.values) {
    for (final pair in list.pairs) {
      pairs.add(pair);
    }
  }
  return pairs;
}

/// Состояние refresh для srflx/relay bindings.
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4),
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
final class CandidateBindingTickState {
  final Map<String, DateTime> lastRefreshAt = {};
}

/// Tick refresh для gathering keepalive targets.
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4).
///
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
List<GatherKeepaliveTarget> tickCandidateBindingRefreshes(
  CandidateBindingRefreshInput input,
) {
  final due = <GatherKeepaliveTarget>[];
  for (final target in input.targets) {
    if (!shouldMaintainCandidateBinding(
      type: target.candidate.type,
      sessionState: input.sessionState,
    )) {
      continue;
    }
    final key = _bindingKey(target);
    final last = input.state.lastRefreshAt[key];
    if (last != null &&
        !shouldRefreshCandidateBinding(
          lastRefreshAt: last,
          now: input.now,
          refreshInterval: input.refreshInterval,
        )) {
      continue;
    }
    due.add(target);
    input.state.lastRefreshAt[key] = input.now;
  }
  return due;
}

String _bindingKey(GatherKeepaliveTarget target) =>
    '${target.candidate.address}:${target.refreshServer}';

/// Результат candidate binding refresh tick.
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4),
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
final class CandidateBindingRefreshTickResult {
  const CandidateBindingRefreshTickResult({required this.paths});

  final List<CandidateBindingRefreshPath> paths;
}

/// Tick + wire-пакеты для srflx/TURN binding refresh.
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11)
/// (R10).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
CandidateBindingRefreshTickResult runCandidateBindingRefreshTick(
  CandidateBindingRefreshInput input,
) {
  final due = tickCandidateBindingRefreshes(input);

  final paths = <CandidateBindingRefreshPath>[];
  for (final target in due) {
    final path = buildCandidateBindingRefreshPath(
      target: target,
      turnCredentials: input.turnCredentials[target.refreshServer],
      turnLifetimeSeconds: input.turnLifetimeSeconds,
    );
    if (path != null) {
      paths.add(path);
    }
  }
  return CandidateBindingRefreshTickResult(paths: paths);
}
