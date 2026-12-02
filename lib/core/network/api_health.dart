import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'remote_exception.dart';

enum ApiAvailability { unknown, available, unavailable }

// Lo que dijo PokeAPI la última vez que se le preguntó algo de verdad.
class ApiHealthController extends Notifier<ApiAvailability> {
  @override
  ApiAvailability build() => ApiAvailability.unknown;

  void reportSuccess() => state = ApiAvailability.available;

  void reportFailure(RemoteException error) {
    state = switch (error) {
      // Sin red no dice nada de la API: eso lo resuelve el monitor de Internet.
      NoNetworkException() => ApiAvailability.unknown,
      // Un 429 responde, pero se niega a atender: para el usuario es lo mismo.
      RemoteTimeoutException() ||
      ServerErrorException() ||
      RateLimitedException() ||
      GraphQLQueryException() ||
      InvalidDataException() => ApiAvailability.unavailable,
    };
  }
}

final apiHealthProvider =
    NotifierProvider<ApiHealthController, ApiAvailability>(
      ApiHealthController.new,
    );
