import 'package:ice/src/errors/ice_exception.dart';
import 'package:ice/src/types/ice_parameters.dart';

/// Результат verify peer ICE (§6.2).
final class PeerIceVerifyResult {
  const PeerIceVerifyResult._({required this.supported, this.reason});

  const PeerIceVerifyResult.success() : this._(supported: true);

  const PeerIceVerifyResult.unsupported(String reason)
    : this._(supported: false, reason: reason);

  final bool supported;
  final String? reason;
}

/// Проверяет ICE support peer из candidate exchange (§6.2).
PeerIceVerifyResult verifyPeerIceSupport(IceParameters peer) {
  try {
    peer.validate();
  } on IceException catch (e) {
    return PeerIceVerifyResult.unsupported(e.message);
  }
  if (peer.candidates.isEmpty) {
    return const PeerIceVerifyResult.unsupported(
      'Peer provided no ICE candidates',
    );
  }
  return const PeerIceVerifyResult.success();
}

/// MUST: peer ICE support перед lite processing (§6.2).
///
/// Tests: `test/spec/rfc_6_2_lite_processing_test.dart`.
void requirePeerIceSupport(IceParameters peer) {
  final result = verifyPeerIceSupport(peer);
  if (!result.supported) {
    throw PeerIceUnsupportedException(
      result.reason ?? 'Peer does not support ICE',
    );
  }
}
