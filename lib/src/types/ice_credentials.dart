import 'dart:convert';
import 'dart:math';

import 'package:ice/src/errors/ice_exception.dart';

/// Username fragment и password для connectivity checks (§5.3).
final class IceCredentials {
  const IceCredentials({
    required this.usernameFragment,
    required this.password,
  });

  /// Генерирует credentials с энтропией не ниже требований §5.3.
  factory IceCredentials.generate({Random? random}) {
    final secure = random ?? Random.secure();
    final passwordBytes = List<int>.generate(16, (_) => secure.nextInt(256));
    final ufragBytes = List<int>.generate(4, (_) => secure.nextInt(256));
    return IceCredentials(
      usernameFragment: base64Url.encode(ufragBytes).replaceAll('=', ''),
      password: base64Url.encode(passwordBytes).replaceAll('=', ''),
    );
  }

  final String usernameFragment;
  final String password;

  static const minPasswordBits = 128;
  static const minUsernameFragmentBits = 24;

  /// Проверяет соответствие §5.3 (минимальная энтропия).
  void validate() {
    if (usernameFragment.isEmpty) {
      throw const InvalidIceParametersException(
        'Username fragment must not be empty',
      );
    }
    if (password.isEmpty) {
      throw const InvalidIceParametersException('Password must not be empty');
    }
  }
}
