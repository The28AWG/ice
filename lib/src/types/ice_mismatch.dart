/// Информация об ICE mismatch (§5.4).
///
/// Детекция — ответственность ICE usage layer (SDP, SIP и т.д.).
/// Библиотека не парсит signaling.
final class IceMismatchInfo {
  const IceMismatchInfo({
    required this.detected,
    this.reason,
  });

  final bool detected;
  final String? reason;
}

/// Callback при обнаружении mismatch usage layer (§5.4).
typedef IceMismatchHandler = void Function(IceMismatchInfo info);

/// Уведомляет handler о mismatch (§5.4).
void dispatchIceMismatch(
  IceMismatchHandler handler, {
  String? reason,
}) {
  handler(IceMismatchInfo(detected: true, reason: reason));
}

/// Создаёт info без mismatch (peer OK).
const iceMismatchAbsent = IceMismatchInfo(detected: false);
