import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/connectivity_banner/connectivity_banner.dart';
import 'package:pokedex/app/connectivity_banner/connectivity_banner_state.dart';
import 'package:pokedex/core/connectivity/network_status.dart';

Widget harness(ConnectivityBannerState state) => ProviderScope(
  overrides: [connectivityBannerProvider.overrideWithValue(state)],
  child: const MaterialApp(home: Scaffold(body: ConnectivityBanner())),
);

void main() {
  testWidgets('offline: texto, icono y etiqueta accesible', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      harness(
        const ConnectivityBannerState(
          network: NetworkStatus.offline,
          isSyncing: false,
        ),
      ),
    );

    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Estado de conexión: Sin conexión')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('online y sincronizando: barra de progreso', (tester) async {
    await tester.pumpWidget(
      harness(
        const ConnectivityBannerState(
          network: NetworkStatus.online,
          isSyncing: true,
        ),
      ),
    );

    expect(find.text('En línea'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
