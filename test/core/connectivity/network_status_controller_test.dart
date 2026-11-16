import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/connectivity/connectivity_monitor.dart';
import 'package:pokedex/core/connectivity/network_status.dart';
import 'package:pokedex/core/connectivity/network_status_controller.dart';

class FakeMonitor implements ConnectivityMonitor {
  final raw = StreamController<NetworkStatus>();

  @override
  Stream<NetworkStatus> watch() => raw.stream;
}

({FakeMonitor monitor, NetworkStatus Function() current}) start() {
  final monitor = FakeMonitor();
  final container = ProviderContainer.test(
    overrides: [connectivityMonitorProvider.overrideWithValue(monitor)],
  );
  container.listen(networkStatusProvider, (_, _) {});
  return (
    monitor: monitor,
    current: () => container.read(networkStatusProvider),
  );
}

void main() {
  testWidgets('un corte de menos de 2 s no cambia el indicador', (
    tester,
  ) async {
    final (:monitor, :current) = start();

    monitor.raw.add(NetworkStatus.online);
    await tester.pump();
    expect(current(), NetworkStatus.online);

    monitor.raw.add(NetworkStatus.offline);
    await tester.pump(const Duration(seconds: 1));
    expect(current(), NetworkStatus.online);

    monitor.raw.add(NetworkStatus.online);
    await tester.pump(const Duration(seconds: 3));
    expect(current(), NetworkStatus.online);
  });

  testWidgets('un corte sostenido pasa a offline a los 2 s', (tester) async {
    final (:monitor, :current) = start();

    monitor.raw.add(NetworkStatus.online);
    await tester.pump();

    monitor.raw.add(NetworkStatus.offline);
    await tester.pump(const Duration(milliseconds: 1900));
    expect(current(), NetworkStatus.online);

    await tester.pump(const Duration(milliseconds: 200));
    expect(current(), NetworkStatus.offline);
  });

  testWidgets('la recuperación es inmediata', (tester) async {
    final (:monitor, :current) = start();

    monitor.raw.add(NetworkStatus.offline);
    await tester.pump();
    expect(current(), NetworkStatus.offline);

    monitor.raw.add(NetworkStatus.online);
    await tester.pump();
    expect(current(), NetworkStatus.online);
  });
}
