sealed class RemoteException implements Exception {
  const RemoteException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class NoNetworkException extends RemoteException {
  const NoNetworkException() : super('sin conexión');
}

final class RemoteTimeoutException extends RemoteException {
  const RemoteTimeoutException() : super('tiempo de espera agotado');
}

final class RateLimitedException extends RemoteException {
  const RateLimitedException({this.retryAfter})
    : super('límite de peticiones alcanzado');
  final Duration? retryAfter;
}

final class ServerErrorException extends RemoteException {
  const ServerErrorException(this.statusCode) : super('error del servidor');
  final int? statusCode;
}

final class GraphQLQueryException extends RemoteException {
  GraphQLQueryException(this.errors) : super(errors.join('; '));
  final List<String> errors;
}

final class InvalidDataException extends RemoteException {
  const InvalidDataException(super.message);
}
