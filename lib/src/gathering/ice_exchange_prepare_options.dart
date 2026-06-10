import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_implementation.dart';

/// Опции подготовки параметров exchange (§5.3).
final class IceExchangePrepareOptions {
  const IceExchangePrepareOptions({
    required this.gathered,
    required this.implementation,
    required this.credentials,
    this.pacingTa,
    this.options = const {},
    this.iceMismatch,
    this.eliminateRedundant = true,
  });

  final List<Candidate> gathered;
  final IceImplementation implementation;
  final IceCredentials credentials;
  final Duration? pacingTa;
  final Set<String> options;
  final bool? iceMismatch;
  final bool eliminateRedundant;
}

