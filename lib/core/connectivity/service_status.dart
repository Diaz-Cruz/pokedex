import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_health.dart';
import 'network_status.dart';
import 'network_status_controller.dart';

enum ServiceStatus { checking, online, offline, unavailable }

// Sin Internet la API ni se mira. Con Internet, solo es "online" si alguna
// petición real ya respondió bien.
ServiceStatus combineStatus(NetworkStatus network, ApiAvailability api) =>
    switch ((network, api)) {
      (NetworkStatus.offline, _) => ServiceStatus.offline,
      (NetworkStatus.checking, _) => ServiceStatus.checking,
      (NetworkStatus.online, ApiAvailability.unavailable) =>
        ServiceStatus.unavailable,
      (NetworkStatus.online, ApiAvailability.available) => ServiceStatus.online,
      (NetworkStatus.online, ApiAvailability.unknown) => ServiceStatus.checking,
    };

final serviceStatusProvider = Provider<ServiceStatus>(
  (ref) => combineStatus(
    ref.watch(networkStatusProvider),
    ref.watch(apiHealthProvider),
  ),
);
