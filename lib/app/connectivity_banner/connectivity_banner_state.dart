import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/service_status.dart';
import '../../core/sync/sync_status.dart';
import '../../features/catalog/presentation/providers/catalog_providers.dart';

class ConnectivityBannerState extends Equatable {
  const ConnectivityBannerState({
    required this.service,
    this.syncStatus,
    this.lastSuccessAt,
  });

  final ServiceStatus service;
  final SyncStatus? syncStatus;
  final DateTime? lastSuccessAt;

  // Esperar un reintento también es estar sincronizando.
  bool get isSyncing =>
      syncStatus == SyncStatus.syncing || syncStatus == SyncStatus.waitingRetry;

  @override
  List<Object?> get props => [service, syncStatus, lastSuccessAt];
}

final connectivityBannerProvider = Provider<ConnectivityBannerState>((ref) {
  final info = ref.watch(catalogSyncInfoProvider).value;
  return ConnectivityBannerState(
    service: ref.watch(serviceStatusProvider),
    syncStatus: info?.status,
    lastSuccessAt: info?.lastSuccessAt,
  );
});
