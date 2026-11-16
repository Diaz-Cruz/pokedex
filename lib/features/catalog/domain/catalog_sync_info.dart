import 'package:equatable/equatable.dart';

import '../../../core/sync/sync_status.dart';

class CatalogSyncInfo extends Equatable {
  const CatalogSyncInfo({
    required this.status,
    this.lastSuccessAt,
    this.remoteTotal,
  });

  final SyncStatus status;
  final DateTime? lastSuccessAt;
  final int? remoteTotal;

  @override
  List<Object?> get props => [status, lastSuccessAt, remoteTotal];
}
