import 'package:equatable/equatable.dart';
import '../../../data/models/sync_status.dart';

abstract class SyncState extends Equatable {
  const SyncState();

  @override
  List<Object?> get props => [];
}

class SyncInitial extends SyncState {}

class SyncInProgress extends SyncState {
  final double progress;
  final int syncedItems;
  final int pendingItems;

  const SyncInProgress({
    required this.progress,
    required this.syncedItems,
    required this.pendingItems,
  });

  @override
  List<Object?> get props => [progress, syncedItems, pendingItems];
}

class SyncSuccess extends SyncState {
  final int syncedCount;
  final DateTime syncTime;
  final int uploadedCount;
  final int downloadedCount;

  const SyncSuccess({
    required this.syncedCount,
    required this.syncTime,
    this.uploadedCount = 0,
    this.downloadedCount = 0,
  });

  @override
  List<Object?> get props => [syncedCount, syncTime, uploadedCount, downloadedCount];
}

class SyncFailure extends SyncState {
  final String error;

  const SyncFailure({required this.error});

  @override
  List<Object?> get props => [error];
}

class SyncStatusLoaded extends SyncState {
  final SyncStatus status;

  const SyncStatusLoaded({required this.status});

  @override
  List<Object?> get props => [status];
}
