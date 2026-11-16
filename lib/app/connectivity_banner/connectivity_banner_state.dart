import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/network_status.dart';
import '../../core/connectivity/network_status_controller.dart';
import '../../core/sync/sync_status.dart';
import '../../features/catalog/presentation/providers/catalog_providers.dart';

class ConnectivityBannerState extends Equatable {
  const ConnectivityBannerState({
    required this.network,
    required this.isSyncing,
    this.lastSuccessAt,
  });

  final NetworkStatus network;
  final bool isSyncing;
  final DateTime? lastSuccessAt;

  @override
  List<Object?> get props => [network, isSyncing, lastSuccessAt];
}

final connectivityBannerProvider = Provider<ConnectivityBannerState>((ref) {
  final info = ref.watch(catalogSyncInfoProvider).value;
  return ConnectivityBannerState(
    network: ref.watch(networkStatusProvider),
    isSyncing: info?.status == SyncStatus.syncing,
    lastSuccessAt: info?.lastSuccessAt,
  );
});
