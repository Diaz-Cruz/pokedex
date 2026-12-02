import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/network/remote_exception.dart';
import 'package:pokedex/core/sync/retry.dart';

void main() {
  late List<Duration> waits;
  Future<void> recordWait(Duration d) async => waits.add(d);
  setUp(() => waits = []);

  test(
    'reintenta fallos pasajeros con esperas crecientes y acaba bien',
    () async {
      var calls = 0;
      final result = await retrying(
        () async {
          if (++calls < 3) throw const ServerErrorException(503);
          return 'ok';
        },
        wait: recordWait,
        random: Random(1),
      );

      expect(result, 'ok');
      expect(waits, hasLength(2));
      // 2 s ±20 % y luego 4 s ±20 %.
      expect(waits[1], greaterThan(waits[0]));
    },
  );

  test('se rinde tras maxAttempts', () async {
    await expectLater(
      retrying<void>(
        () async => throw const RemoteTimeoutException(),
        wait: recordWait,
      ),
      throwsA(isA<RemoteTimeoutException>()),
    );
    // 4 intentos = 3 esperas.
    expect(waits, hasLength(3));
  });

  test('sin red no se reintenta: se espera a la reconexión', () async {
    await expectLater(
      retrying<void>(
        () async => throw const NoNetworkException(),
        wait: recordWait,
      ),
      throwsA(isA<NoNetworkException>()),
    );
    expect(waits, isEmpty);
  });

  test('un error GraphQL no se reintenta: fallaría igual', () async {
    await expectLater(
      retrying<void>(
        () async => throw GraphQLQueryException(['campo desconocido']),
        wait: recordWait,
      ),
      throwsA(isA<GraphQLQueryException>()),
    );
    expect(waits, isEmpty);
  });

  test('respeta Retry-After si es mayor que el backoff', () async {
    var calls = 0;
    await retrying(() async {
      if (++calls == 1) {
        throw const RateLimitedException(retryAfter: Duration(seconds: 30));
      }
    }, wait: recordWait);
    expect(waits.single, const Duration(seconds: 30));
  });

  test('la espera nunca supera el tope, ni con el azar al máximo', () {
    const policy = RetryPolicy();
    for (var attempt = 1; attempt <= 12; attempt++) {
      expect(
        policy.delayFor(attempt, Random(attempt)),
        lessThanOrEqualTo(policy.maxDelay * 1.2),
      );
    }
  });
}
