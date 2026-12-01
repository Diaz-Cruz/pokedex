import '../../../../core/error/failure.dart';

String failureMessage(Failure? failure) => switch (failure) {
  NetworkFailure() =>
    'Aún no hay Pokémon descargados y no hay conexión. '
        'Conéctate a Internet y pulsa Reintentar.',
  TimeoutFailure() => 'PokeAPI tardó demasiado en responder.',
  RateLimitFailure() =>
    'Se alcanzó el límite de peticiones de PokeAPI. Espera unos minutos.',
  ServerFailure() => 'PokeAPI no está disponible en este momento.',
  InvalidDataFailure() => 'PokeAPI devolvió datos que no se pudieron usar.',
  UnexpectedFailure() => 'Ocurrió un error inesperado.',
  null => 'No se pudo cargar el catálogo.',
};

String detailFailureMessage(Failure failure) => failure is NetworkFailure
    ? 'Este Pokémon todavía no está guardado en el teléfono y no hay conexión. '
          'Conéctate y pulsa Reintentar.'
    : failureMessage(failure);
