import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import 'network_status.dart';

abstract interface class ConnectivityMonitor {
  Stream<NetworkStatus> watch();
}

class InternetConnectivityMonitor implements ConnectivityMonitor {
  InternetConnectivityMonitor({
    Connectivity? connectivity,
    InternetConnection? internet,
  }) : _connectivity = connectivity ?? Connectivity(),
       _internet =
           internet ??
           InternetConnection.createInstance(
             checkInterval: const Duration(seconds: 10),
             useDefaultOptions: false,
             customCheckOptions: [
               InternetCheckOption(uri: Uri.parse('https://one.one.one.one')),
               InternetCheckOption(uri: Uri.parse('https://icanhazip.com')),
             ],
           );

  final Connectivity _connectivity;
  final InternetConnection _internet;

  @override
  Stream<NetworkStatus> watch() {
    StreamSubscription<InternetStatus>? periodic;
    StreamSubscription<List<ConnectivityResult>>? interfaces;
    late final StreamController<NetworkStatus> controller;

    NetworkStatus fromInternet(bool ok) =>
        ok ? NetworkStatus.online : NetworkStatus.offline;

    controller = StreamController<NetworkStatus>(
      onListen: () {
        controller.add(NetworkStatus.checking);

        periodic = _internet.onStatusChange.listen(
          (s) => controller.add(fromInternet(s == InternetStatus.connected)),
        );

        interfaces = _connectivity.onConnectivityChanged.listen((
          results,
        ) async {
          if (results.every((r) => r == ConnectivityResult.none)) {
            controller.add(NetworkStatus.offline);
            return;
          }
          controller.add(NetworkStatus.checking);
          controller.add(fromInternet(await _internet.hasInternetAccess));
        });
      },
      onCancel: () async {
        await periodic?.cancel();
        await interfaces?.cancel();
      },
    );

    return controller.stream;
  }
}

final connectivityMonitorProvider = Provider<ConnectivityMonitor>(
  (ref) => InternetConnectivityMonitor(),
);
