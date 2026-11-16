sealed class Failure implements Exception {
  const Failure();
}

final class NetworkFailure extends Failure {
  const NetworkFailure();
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure();
}

final class RateLimitFailure extends Failure {
  const RateLimitFailure(this.retryAfter);
  final Duration? retryAfter;
}

final class ServerFailure extends Failure {
  const ServerFailure();
}

final class InvalidDataFailure extends Failure {
  const InvalidDataFailure();
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(this.detail);
  final String detail;
}
