/// Режим bind ICE transport.
enum PeerBindMode {
  /// Все gatherable IPv4 интерфейсы (без loopback).
  auto,

  /// Только 127.0.0.1.
  loopback,

  /// Явный IP из `--bind <ip>`.
  specific,
}

/// Параметры bind из `--bind`.
final class PeerBindConfig {
  const PeerBindConfig({required this.mode, this.address});

  factory PeerBindConfig.parse(String? raw) {
    if (raw == null || raw == 'auto' || raw == 'any') {
      return const PeerBindConfig(mode: PeerBindMode.auto);
    }
    if (raw == 'loopback' || raw == '127.0.0.1' || raw == '::1') {
      return const PeerBindConfig(mode: PeerBindMode.loopback);
    }
    return PeerBindConfig(mode: PeerBindMode.specific, address: raw);
  }

  final PeerBindMode mode;
  final String? address;
}
