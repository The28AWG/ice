# RFC 8445 §5.4 — ICE Mismatch

> **Статус**: `done`
> **Код**: `lib/src/types/ice_mismatch.dart`
> **Тесты**: `test/spec/rfc_5_4_ice_mismatch_test.dart`

## Нормативные требования

| ID | RFC | Требование | Уровень |
|----|-----|------------|---------|
| R1 | §5.4 | ICE mismatch — signaling altered candidates (ALG) | MUST understand |
| R2 | §5.4 | Detection/conveyance — defined per ICE usage, not ICE core | N/A |
| R3 | §5.3 | Boolean flag to peer when usage supports it | MUST (hook) |

## Scope пакета `ice`

Библиотека предоставляет **тип и callback**, не детекцию в SDP:

```dart
typedef IceMismatchHandler = void Function(IceMismatchInfo info);
final class IceMismatchInfo { bool detected; String? reason; }
```

Детекция — ответственность usage layer (WebRTC, SIP).

## Implementation status

- [x] `IceMismatchInfo`, `IceMismatchHandler` (`ice_mismatch.dart`)
- [x] `dispatchIceMismatch` — callback для usage layer
- [x] `IceParameters.iceMismatch` — boolean flag для peer (§5.3 R3)
- [x] `withIceMismatchReported`, `mismatchInfo`, `peerReportsIceMismatch`
- [x] Нет SDP parsing — детекция вне пакета

## Чеклист для ИИ-ревью

```
[x] Нет SDP parsing для mismatch
[x] Документировано: usage protocol implements detection
[x] Flag в IceParameters для peer notify
```
