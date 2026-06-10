import 'dart:typed_data';

/// STUN/TCP framing: 16-bit length + body (RFC 5389 §12).

Uint8List encodeTcpStunFrame(Uint8List payload) {
  final length = payload.length;
  return Uint8List.fromList([
    (length >> 8) & 0xff,
    length & 0xff,
    ...payload,
  ]);
}

void feedTcpStunFrames(
  Uint8List chunk,
  List<int> buffer,
  void Function(Uint8List frame) onFrame,
) {
  buffer.addAll(chunk);
  while (true) {
    if (buffer.length < 2) {
      return;
    }
    final length = (buffer.first << 8) | buffer[1];
    final frameSize = length + 2;
    if (frameSize > buffer.length) {
      return;
    }
    onFrame(Uint8List.fromList(buffer.sublist(2, frameSize)));
    buffer.removeRange(0, frameSize);
  }
}
