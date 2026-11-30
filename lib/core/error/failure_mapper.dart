import '../network/remote_exception.dart';
import 'failure.dart';

Failure toFailure(Object error) {
  if (error is Failure) return error;
  if (error is RemoteException) {
    return switch (error) {
      NoNetworkException() => const NetworkFailure(),
      RemoteTimeoutException() => const TimeoutFailure(),
      RateLimitedException(:final retryAfter) => RateLimitFailure(retryAfter),
      ServerErrorException() => const ServerFailure(),
      GraphQLQueryException() ||
      InvalidDataException() => const InvalidDataFailure(),
    };
  }
  return UnexpectedFailure(error.toString());
}
