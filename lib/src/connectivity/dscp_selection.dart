import 'package:ice/src/types/ice_dscp_marking.dart';

/// Выбирает один DSCP для connectivity check (§7.2.3).
IceDscpMarking? selectConnectivityCheckDscp(
  Iterable<IceDscpMarking> dataMarkings,
) {
  for (final marking in dataMarkings) {
    return marking;
  }
  return null;
}
