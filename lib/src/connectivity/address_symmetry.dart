import 'package:ice/src/types/transport_address.dart';

/// Проверяет симметрию адресов request/response (§7.2.5.2.1, §7.2.5.3).
bool isSymmetricTransportAddresses({
  required TransportAddress requestSource,
  required TransportAddress requestDestination,
  required TransportAddress responseSource,
  required TransportAddress responseDestination,
}) =>
    responseSource == requestDestination &&
    responseDestination == requestSource;
