library;

import 'failure.dart';

final class FailureException implements Exception {
  const FailureException(this.failure);

  final Failure failure;

  @override
  String toString() => 'FailureException(${failure.runtimeType})';
}
