import 'package:ice/src/types/candidate.dart';

/// Учёт использования local candidate несколькими ICE-сессиями (§8.3.1, forking).
final class CandidateSessionRegistry {
  final Map<String, Set<String>> _sessionsByKey = {};

  /// Регистрирует использование кандидата сессией.
  void register(Candidate candidate, String sessionId) {
    final key = _candidateKey(candidate);
    _sessionsByKey.putIfAbsent(key, () => {}).add(sessionId);
  }

  /// Снимает регистрацию при завершении сессии.
  void unregister(Candidate candidate, String sessionId) {
    _sessionsByKey[_candidateKey(candidate)]?.remove(sessionId);
  }

  /// Число активных сессий, использующих кандидат.
  int activeSessions(Candidate candidate) =>
      _sessionsByKey[_candidateKey(candidate)]?.length ?? 0;

  String _candidateKey(Candidate candidate) =>
      '${candidate.foundation.value}:'
      '${candidate.base.host}:${candidate.base.port}:'
      '${candidate.componentId}';
}
