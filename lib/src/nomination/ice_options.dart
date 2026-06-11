import 'package:ice/src/types/ice_parameters.dart';

/// ICE session options (§10).
///
/// RFC 8445
/// [§10](https://datatracker.ietf.org/doc/html/rfc8445#section-10).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
// ignore: avoid_classes_with_only_static_members — namespace для §10 констант
abstract final class IceOptions {
  static const ice2 = IceParameters.ice2Option;

  /// ice2 запрещает aggressive nomination (§8.1.1, §10).
  static bool supportsIce2(Set<String> options) => options.contains(ice2);
}
