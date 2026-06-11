import 'package:ice/src/keepalive/keepalive_config.dart';
import 'package:ice/src/keepalive/stun_keepalive.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Менеджер STUN keepalives на selected pairs (§11).
///
/// RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
final class KeepaliveManager {
  /// Создаёт менеджер с [KeepaliveConfig] (§11).
  KeepaliveManager({KeepaliveConfig config = const KeepaliveConfig()})
    : _tr = config.resolvedTr();

  final Duration _tr;
  final Map<String, DateTime> _lastPacketAt = {};
  final Set<String> _selectedPairKeys = {};
  bool _active = true;
  IceSessionState _sessionState = IceSessionState.running;

  /// Обновляет selected pairs — keepalive только на них (§11).
  void updateSelectedPairs(List<CandidatePair> pairs) {
    _selectedPairKeys.clear();
    for (final pair in pairs) {
      _selectedPairKeys.add(_pairKey(pair));
    }
  }

  /// Регистрирует отправку data/keepalive на паре.
  void onPacketSent(CandidatePair pair, DateTime now) {
    _lastPacketAt[_pairKey(pair)] = now;
  }

  /// Обновляет session state; при Failed останавливает keepalives (§11).
  void setSessionState(IceSessionState state) {
    _sessionState = state;
    if (state == IceSessionState.failed) {
      stop();
    }
  }

  /// Останавливает все keepalives (§11).
  void stop() {
    _active = false;
    _lastPacketAt.clear();
    _selectedPairKeys.clear();
  }

  /// Останавливает keepalives для stream (§11).
  void removeStream(String streamId) {
    final prefix = '$streamId:';
    final keys = _lastPacketAt.keys.toList();
    for (final key in keys) {
      if (key.startsWith(prefix)) {
        _lastPacketAt.remove(key);
      }
    }
  }

  /// Пары, которым нужен keepalive сейчас.
  List<KeepaliveSendPath> collectDueKeepalives({
    required List<CandidatePair> candidatePairs,
    required DateTime now,
  }) {
    if (!_active || _sessionState == IceSessionState.failed) {
      return const [];
    }

    final due = <KeepaliveSendPath>[];
    for (final pair in _pairsToMaintain(candidatePairs)) {
      final key = _pairKey(pair);
      final last = _lastPacketAt[key];
      if (last != null && now.difference(last) < _tr) {
        continue;
      }
      due.add(buildKeepaliveForPair(pair));
    }
    return due;
  }

  List<CandidatePair> _pairsToMaintain(List<CandidatePair> allPairs) {
    if (_selectedPairKeys.isNotEmpty) {
      final selected = <CandidatePair>[];
      for (final pair in allPairs) {
        if (_selectedPairKeys.contains(_pairKey(pair))) {
          selected.add(pair);
        }
      }
      return selected;
    }
    return allPairs;
  }

  String _pairKey(CandidatePair pair) =>
      '${pair.local.address.host}:${pair.local.address.port}:'
      '${pair.remote.address.host}:${pair.remote.address.port}:'
      '${pair.local.componentId}';
}
