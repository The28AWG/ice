/// STUN short-term credentials для connectivity checks (§7.2.2, §7.3).
library;

/// Username = `remoteUfrag:localUfrag` (§7.2.2).
String formCheckUsername({
  required String localUsernameFragment,
  required String remoteUsernameFragment,
}) => '$remoteUsernameFragment:$localUsernameFragment';

/// Проверяет USERNAME на сервере: первая часть = local ufrag (§7.3).
bool validateServerUsername({
  required String username,
  required String localUsernameFragment,
}) {
  final parts = username.split(':');
  if (parts.length != 2 || parts.first.isEmpty || parts[1].isEmpty) {
    return false;
  }
  return parts.first == localUsernameFragment;
}

/// Remote ufrag из USERNAME — часть после `:` (§7.3.1.4).
String? parseRemoteUsernameFragment(String username) {
  final parts = username.split(':');
  if (parts.length != 2 || parts[1].isEmpty) {
    return null;
  }
  return parts[1];
}
