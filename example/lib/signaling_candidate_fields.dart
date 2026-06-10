import 'package:ice/ice.dart';

/// Поля candidate из JSON signaling.
final class SignalingCandidateFields {
  const SignalingCandidateFields({
    required this.host,
    required this.port,
    required this.protocol,
    required this.type,
    required this.priority,
    required this.foundation,
    required this.componentId,
    required this.baseHost,
    required this.basePort,
    this.relatedHost,
    this.relatedPort,
  });

  final String host;
  final int port;
  final String protocol;
  final String type;
  final int priority;
  final String foundation;
  final int componentId;
  final String baseHost;
  final int basePort;
  final String? relatedHost;
  final int? relatedPort;
}

SignalingCandidateFields? parseSignalingCandidateFields(
  Map<String, Object?> json,
) {
  final host = json['host'];
  final port = json['port'];
  final protocol = json['protocol'];
  final type = json['type'];
  final priority = json['priority'];
  final foundation = json['foundation'];
  final componentId = json['componentId'];
  final baseHost = json['baseHost'];
  final basePort = json['basePort'];
  if (host is! String ||
      port is! int ||
      protocol is! String ||
      type is! String ||
      priority is! int ||
      foundation is! String ||
      componentId is! int ||
      baseHost is! String ||
      basePort is! int) {
    return null;
  }
  final relatedHost = json['relatedHost'];
  final relatedPort = json['relatedPort'];
  return SignalingCandidateFields(
    host: host,
    port: port,
    protocol: protocol,
    type: type,
    priority: priority,
    foundation: foundation,
    componentId: componentId,
    baseHost: baseHost,
    basePort: basePort,
    relatedHost: relatedHost is String ? relatedHost : null,
    relatedPort: relatedPort is int ? relatedPort : null,
  );
}

Candidate candidateFromSignalingFields(SignalingCandidateFields fields) {
  final transport = TransportProtocol.values.byName(fields.protocol);
  return Candidate(
    address: TransportAddress(
      host: fields.host,
      port: fields.port,
      protocol: transport,
    ),
    type: CandidateType.values.byName(fields.type),
    priority: fields.priority,
    foundation: Foundation.create(fields.foundation),
    base: TransportAddress(
      host: fields.baseHost,
      port: fields.basePort,
      protocol: transport,
    ),
    componentId: fields.componentId,
    relatedAddress: fields.relatedHost != null && fields.relatedPort != null
        ? TransportAddress(
            host: fields.relatedHost!,
            port: fields.relatedPort!,
            protocol: transport,
          )
        : null,
  );
}
