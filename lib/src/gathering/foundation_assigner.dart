import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_address.dart';
import 'package:ice/src/types/transport_protocol.dart';

/// Ключ foundation (§5.1.1.3).
String gatheringFoundationKey({
  required CandidateType type,
  required String baseHost,
  required TransportProtocol protocol,
  String? serverHost,
}) =>
    '${type.name}:$baseHost:${serverHost ?? ''}:${protocol.name}';

/// Метаданные server-кандидата для foundation (§5.1.1.3).
final class ServerCandidateMeta {
  const ServerCandidateMeta({this.server});

  final TransportAddress? server;
}

/// Назначает foundation кандидатам gathering (§5.1.1.3).
List<Candidate> assignGatheringFoundations(
  List<Candidate> candidates,
  Map<Candidate, ServerCandidateMeta> meta,
) {
  final keyToFoundation = <String, Foundation>{};
  var index = 0;

  for (final candidate in candidates) {
    final serverHost = meta[candidate]?.server?.host;
    final key = gatheringFoundationKey(
      type: candidate.type,
      baseHost: candidate.base.host,
      protocol: candidate.base.protocol,
      serverHost: serverHost,
    );
    keyToFoundation.putIfAbsent(key, () {
      final foundation = Foundation.create('gather:$index');
      index++;
      return foundation;
    });
  }

  final result = <Candidate>[];
  for (final candidate in candidates) {
    final serverHost = meta[candidate]?.server?.host;
    final key = gatheringFoundationKey(
      type: candidate.type,
      baseHost: candidate.base.host,
      protocol: candidate.base.protocol,
      serverHost: serverHost,
    );
    result.add(
      candidate.copyWith(foundation: keyToFoundation[key]!),
    );
  }
  return result;
}
