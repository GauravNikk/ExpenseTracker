import 'package:equatable/equatable.dart';

enum SyncState {
  idle,
  syncing,
  success,
  error,
}

class SyncStatus extends Equatable {
  final SyncState state;
  final DateTime? lastSyncTime;
  final String? errorMessage;
  final int pendingItems;
  final int syncedItems;
  final int uploadedCount;
  final int downloadedCount;

  const SyncStatus({
    this.state = SyncState.idle,
    this.lastSyncTime,
    this.errorMessage,
    this.pendingItems = 0,
    this.syncedItems = 0,
    this.uploadedCount = 0,
    this.downloadedCount = 0,
  });

  bool get isSyncing => state == SyncState.syncing;
  bool get isError => state == SyncState.error;
  bool get isSuccess => state == SyncState.success;

  @override
  List<Object?> get props => [
    state,
    lastSyncTime,
    errorMessage,
    pendingItems,
    syncedItems,
    uploadedCount,
    downloadedCount,
  ];

  SyncStatus copyWith({
    SyncState? state,
    DateTime? lastSyncTime,
    String? errorMessage,
    int? pendingItems,
    int? syncedItems,
    int? uploadedCount,
    int? downloadedCount,
  }) {
    return SyncStatus(
      state: state ?? this.state,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      errorMessage: errorMessage ?? this.errorMessage,
      pendingItems: pendingItems ?? this.pendingItems,
      syncedItems: syncedItems ?? this.syncedItems,
      uploadedCount: uploadedCount ?? this.uploadedCount,
      downloadedCount: downloadedCount ?? this.downloadedCount,
    );
  }
}