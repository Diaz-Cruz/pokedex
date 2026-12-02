import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connectivity_monitor.dart';
import 'network_status.dart';

class NetworkStatusController extends Notifier<NetworkStatus> {
  // Histéresis: una pérdida de red solo cuenta si dura 2 s. Sin esto el
  // indicador parpadearía con cada microcorte.
  static const offlineGrace = Duration(seconds: 2);

  Timer? _pendingOffline;

  @override
  NetworkStatus build() {
    final subscription = ref
        .watch(connectivityMonitorProvider)
        .watch()
        .listen(_onRaw);
    ref.onDispose(() {
      subscription.cancel();
      _pendingOffline?.cancel();
    });
    return NetworkStatus.checking;
  }

  void _onRaw(NetworkStatus raw) {
    switch (raw) {
      case NetworkStatus.online:
        _pendingOffline?.cancel();
        _pendingOffline = null;
        state = NetworkStatus.online;

      case NetworkStatus.offline when state == NetworkStatus.online:
        _pendingOffline ??= Timer(offlineGrace, () {
          _pendingOffline = null;
          state = NetworkStatus.offline;
        });

      case NetworkStatus.offline:
        state = NetworkStatus.offline;

      case NetworkStatus.checking:
        break;
    }
  }
}

final networkStatusProvider =
    NotifierProvider<NetworkStatusController, NetworkStatus>(
      NetworkStatusController.new,
    );
