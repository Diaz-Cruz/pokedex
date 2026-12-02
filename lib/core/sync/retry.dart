import 'dart:math';

import '../network/remote_exception.dart';

class RetryPolicy {
  const RetryPolicy({
    this.maxAttempts = 4,
    this.baseDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(seconds: 60),
  });

  // Intentos totales, contando el primero.
  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;

  // 2 s, 4 s, 8 s… con un tope y ±20 % de azar, para que muchos clientes que
  // fallaron a la vez no reintenten todos en el mismo instante.
  Duration delayFor(int failedAttempts, Random random) {
    final exponential = baseDelay * pow(2, failedAttempts - 1);
    final capped = exponential > maxDelay ? maxDelay : exponential;
    final jitter = 0.8 + random.nextDouble() * 0.4;
    return capped * jitter;
  }
}

// Solo los fallos probablemente pasajeros merecen otro intento. Sin red se
// espera a la reconexión; un error GraphQL o datos inválidos fallarían igual.
bool isTransient(Object error) =>
    error is RemoteTimeoutException ||
    error is ServerErrorException ||
    error is RateLimitedException;

Future<T> retrying<T>(
  Future<T> Function() task, {
  RetryPolicy policy = const RetryPolicy(),
  bool Function(Object error) shouldRetry = isTransient,
  void Function(int attempt, Duration delay, Object error)? onRetry,
  Future<void> Function(Duration delay) wait = Future<void>.delayed,
  Random? random,
}) async {
  final rng = random ?? Random();
  var failed = 0;
  while (true) {
    try {
      return await task();
    } catch (error) {
      failed++;
      if (failed >= policy.maxAttempts || !shouldRetry(error)) rethrow;
      var delay = policy.delayFor(failed, rng);
      // Si el servidor dijo cuánto esperar, se respeta.
      if (error is RateLimitedException) {
        final retryAfter = error.retryAfter;
        if (retryAfter != null && retryAfter > delay) delay = retryAfter;
      }
      onRetry?.call(failed, delay, error);
      await wait(delay);
    }
  }
}
