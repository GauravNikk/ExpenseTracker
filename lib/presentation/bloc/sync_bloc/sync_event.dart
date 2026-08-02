import 'package:equatable/equatable.dart';

abstract class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

class StartSyncEvent extends SyncEvent {
  final bool isManual;
  const StartSyncEvent({this.isManual = false});

  @override
  List<Object?> get props => [isManual];
}

class LoadSyncStatusEvent extends SyncEvent {}
