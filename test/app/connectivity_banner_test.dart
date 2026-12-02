import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/connectivity_banner/connectivity_banner.dart';
import 'package:pokedex/app/connectivity_banner/connectivity_banner_state.dart';
import 'package:pokedex/core/connectivity/service_status.dart';
import 'package:pokedex/core/sync/sync_status.dart';

Widget harness(ConnectivityBannerState state) => ProviderScope(
  overrides: [connectivityBannerProvider.overrideWithValue(state)],
  child: const MaterialApp(home: Scaffold(body: ConnectivityBanner())),
);

void main() {
  testWidgets('sin conexión: texto, icono y etiqueta accesible', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      harness(const ConnectivityBannerState(service: ServiceStatus.offline)),
    );

    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    expect(find.textContaining('Datos locales'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Estado de conexión: Sin conexión')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('servicio no disponible: aviso propio, nunca «En línea»', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const ConnectivityBannerState(service: ServiceStatus.unavailable),
      ),
    );

    expect(find.text('Servicio no disponible'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.textContaining('API sin respuesta'), findsOneWidget);
    expect(find.text('En línea'), findsNothing);
  });

  testWidgets('servicio no disponible esperando un reintento lo dice', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const ConnectivityBannerState(
          service: ServiceStatus.unavailable,
          syncStatus: SyncStatus.waitingRetry,
        ),
      ),
    );

    expect(find.textContaining('reintentando'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('en línea y sincronizando: estado propio y barra de progreso', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const ConnectivityBannerState(
          service: ServiceStatus.online,
          syncStatus: SyncStatus.syncing,
        ),
      ),
    );

    expect(find.text('Sincronizando…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('en línea: muestra la vigencia de los datos', (tester) async {
    await tester.pumpWidget(
      harness(
        ConnectivityBannerState(
          service: ServiceStatus.online,
          syncStatus: SyncStatus.completed,
          lastSuccessAt: DateTime.now(),
        ),
      ),
    );

    expect(find.text('En línea'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);
    expect(find.textContaining('Última sync'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('comprobando: todavía sin respuesta de la API', (tester) async {
    await tester.pumpWidget(
      harness(const ConnectivityBannerState(service: ServiceStatus.checking)),
    );

    expect(find.text('Comprobando conexión…'), findsOneWidget);
    expect(find.text('Sin datos sincronizados todavía'), findsOneWidget);
  });
}
