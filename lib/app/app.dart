import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/connectivity/network_status.dart';
import '../core/connectivity/network_status_controller.dart';
import '../core/connectivity/service_status.dart';
import '../core/network/api_health.dart';
import '../core/network/graphql_gateway.dart';
import '../core/network/remote_exception.dart';
import '../core/sync/retry.dart';
import '../core/ui/app_theme.dart';
import '../features/catalog/presentation/providers/catalog_providers.dart';
import '../l10n/app_localizations.dart';
import 'connectivity_banner/connectivity_banner.dart';
import 'router.dart';

class PokedexApp extends ConsumerStatefulWidget {
  const PokedexApp({super.key});

  @override
  ConsumerState<PokedexApp> createState() => _PokedexAppState();
}

class _PokedexAppState extends ConsumerState<PokedexApp> {
  static const _integrityInterval = Duration(minutes: 2);

  Timer? _integrityTimer;
  bool _recoveringApi = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_startSync()),
    );
    // Comprobar es local y no gasta peticiones; aun así solo se hace con el
    // servicio disponible, porque restaurar sí necesita la API.
    _integrityTimer = Timer.periodic(_integrityInterval, (_) {
      if (ref.read(serviceStatusProvider) == ServiceStatus.online) {
        unawaited(_verifyIntegrity());
      }
    });
  }

  @override
  void dispose() {
    _integrityTimer?.cancel();
    super.dispose();
  }

  Future<void> _startSync() async {
    await ref.read(pokemonRepositoryProvider).recoverInterruptedSync();
    await _syncAndVerify();
  }

  Future<void> _syncAndVerify() async {
    await ref.read(catalogRefreshProvider.notifier).refresh();
    await _verifyIntegrity();
  }

  // Si la restauración falla (sin red, API caída), los datos quedan como
  // estaban y la siguiente comprobación lo vuelve a intentar.
  Future<void> _verifyIntegrity() async {
    try {
      await ref.read(pokemonRepositoryProvider).verifyIntegrity();
    } catch (_) {}
  }

  // Mientras la API está caída se la vuelve a comprobar con backoff, sin
  // esperar a que el usuario haga algo. Si vuelve, se reanuda el sync.
  Future<void> _recoverApi() async {
    if (_recoveringApi) return;
    _recoveringApi = true;
    try {
      await retrying(
        () async {
          if (!await ref.read(graphqlGatewayProvider).checkHealth()) {
            throw const ServerErrorException(null);
          }
        },
        onRetry: (attempt, delay, _) => debugPrint(
          '[salud] API caída; nueva comprobación en ${delay.inSeconds} s',
        ),
      );
      await ref.read(catalogRefreshProvider.notifier).refresh();
    } catch (_) {
      // Sigue caída tras el último intento: la próxima oportunidad es
      // «Reintentar», la reconexión o apagar el simulador.
    } finally {
      _recoveringApi = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(networkStatusProvider, (previous, next) {
      if (next != NetworkStatus.online || previous == NetworkStatus.online) {
        return;
      }
      // Tener salida a Internet no basta: se pregunta a la API de verdad.
      unawaited(ref.read(graphqlGatewayProvider).checkHealth());
      if (previous == NetworkStatus.offline) unawaited(_syncAndVerify());
    });
    ref.listen(apiHealthProvider, (previous, next) {
      if (next == ApiAvailability.unavailable &&
          previous != ApiAvailability.unavailable) {
        unawaited(_recoverApi());
      }
    });

    return MaterialApp.router(
      title: 'Pokédex',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      // Español primero: es el idioma al que se cae si el del teléfono no
      // es ninguno de los dos.
      supportedLocales: const [Locale('es'), Locale('en')],
      routerConfig: ref.watch(routerProvider),
      // El indicador va aquí y no en una pantalla: envuelve al router
      // entero, así queda visible en todas, también sobre las hojas
      // inferiores. Se dibuja al pie, bajo la navegación.
      builder: (context, child) => Column(
        children: [
          Expanded(
            // El indicador ya ocupa el borde inferior de la pantalla: sin
            // esto la navegación volvería a dejar ese hueco.
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: child!,
            ),
          ),
          const ConnectivityBanner(),
        ],
      ),
    );
  }
}
