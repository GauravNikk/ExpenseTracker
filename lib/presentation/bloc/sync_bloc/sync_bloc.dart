import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/expense.dart';
import '../../../data/models/sync_status.dart' as sync_model;
import '../../../data/repositories/expense_repository_impl.dart';
import 'sync_event.dart';
import 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final ExpenseRepository _expenseRepository;

  SyncBloc(this._expenseRepository) : super(SyncInitial()) {
    on<StartSyncEvent>(_onStartSync);
    on<LoadSyncStatusEvent>(_onLoadSyncStatus);

    // Automatically trigger loading the status on creation
    add(LoadSyncStatusEvent());
  }

  Future<void> _onLoadSyncStatus(
    LoadSyncStatusEvent event,
    Emitter<SyncState> emit,
  ) async {
    try {
      final box = await Hive.openBox(AppConstants.syncStatusBoxName);
      final stateStr = box.get('state', defaultValue: 'idle') as String;
      final lastSyncTimeMs = box.get('lastSyncTime') as int?;
      final errorMessage = box.get('errorMessage') as String?;
      final pendingItems = box.get('pendingItems', defaultValue: 0) as int;
      final syncedItems = box.get('syncedItems', defaultValue: 0) as int;
      final uploadedCount = box.get('uploadedCount', defaultValue: 0) as int;
      final downloadedCount = box.get('downloadedCount', defaultValue: 0) as int;

      final lastSyncTime = lastSyncTimeMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastSyncTimeMs)
          : null;

      final stateEnum = sync_model.SyncState.values.firstWhere(
        (e) => e.name == stateStr,
        orElse: () => sync_model.SyncState.idle,
      );

      final status = sync_model.SyncStatus(
        state: stateEnum,
        lastSyncTime: lastSyncTime,
        errorMessage: errorMessage,
        pendingItems: pendingItems,
        syncedItems: syncedItems,
        uploadedCount: uploadedCount,
        downloadedCount: downloadedCount,
      );

      emit(SyncStatusLoaded(status: status));
    } catch (e, stackTrace) {
      print('Sync Status Load Error: $e');
      print(stackTrace);
      emit(SyncFailure(error: 'Failed to load sync status: ${e.toString()}'));
    }
  }

  Future<void> _onStartSync(
    StartSyncEvent event,
    Emitter<SyncState> emit,
  ) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        emit(const SyncFailure(error: 'You must be logged in to sync data.'));
        return;
      }

      final localExpenses = await _expenseRepository.getExpenses();
      final localExpensesMap = {for (var e in localExpenses) e.id: e};

      // Load Hive box to check last sync time and synced items count
      final box = await Hive.openBox(AppConstants.syncStatusBoxName);
      final lastSyncTimeMs = box.get('lastSyncTime') as int?;
      final lastSyncTime = lastSyncTimeMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastSyncTimeMs)
          : null;
      final syncedItems = box.get('syncedItems', defaultValue: 0) as int;
      final savedUploadedCount = box.get('uploadedCount', defaultValue: 0) as int;
      final savedDownloadedCount = box.get('downloadedCount', defaultValue: 0) as int;

      final isWithin24Hours = lastSyncTime != null && DateTime.now().difference(lastSyncTime).inHours < 24;
      final hasNoNewBills = localExpenses.length <= syncedItems;

      if (isWithin24Hours && hasNoNewBills && !event.isManual) {
        emit(SyncSuccess(
          syncedCount: 0,
          syncTime: lastSyncTime,
          uploadedCount: savedUploadedCount,
          downloadedCount: savedDownloadedCount,
        ));
        return;
      }

      emit(const SyncInProgress(
        progress: 0.0,
        syncedItems: 0,
        pendingItems: 1,
      ));

      // Reference to Realtime Database using explicit regional URL
      final DatabaseReference dbRef = FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: "https://pindpanda-default-rtdb.asia-southeast1.firebasedatabase.app",
      ).ref().child('users/${currentUser.uid}/expenses');

      // Fetch remote expenses with a 10 second timeout limit
      final snapshot = await dbRef.get().timeout(const Duration(seconds: 10));
      final Map<String, Expense> remoteExpensesMap = {};

      if (snapshot.exists) {
        final data = snapshot.value as Map?;
        if (data != null) {
          data.forEach((key, val) {
            if (val is Map) {
              try {
                final id = key.toString();
                final title = val['title']?.toString() ?? '';
                final amount = double.tryParse(val['amount']?.toString() ?? '0') ?? 0.0;
                final dateStr = val['date']?.toString() ?? '';
                final date = DateTime.tryParse(dateStr) ?? DateTime.now();
                final categoryStr = val['category']?.toString() ?? '';

                final category = ExpenseCategory.values.firstWhere(
                  (c) => c.toString() == categoryStr || c.name == categoryStr,
                  orElse: () => ExpenseCategory.other,
                );
                final note = val['note']?.toString();

                final exp = Expense(
                  id: id,
                  title: title,
                  amount: amount,
                  date: date,
                  category: category,
                  note: note,
                );
                remoteExpensesMap[id] = exp;
              } catch (e) {
                // Ignore bad remote records
              }
            }
          });
        }
      }

      // Calculate merge differences
      final List<Expense> toUpload = [];
      for (var local in localExpenses) {
        if (local.category == ExpenseCategory.shopping && !event.isManual) {
          continue;
        }
        if (!remoteExpensesMap.containsKey(local.id)) {
          toUpload.add(local);
        }
      }

      final List<Expense> toDownload = [];
      for (var remote in remoteExpensesMap.values) {
        if (remote.category == ExpenseCategory.shopping && !event.isManual) {
          continue;
        }
        if (!localExpensesMap.containsKey(remote.id)) {
          toDownload.add(remote);
        }
      }

      final totalItems = toUpload.length + toDownload.length;

      if (totalItems == 0) {
        final syncTime = DateTime.now();
        emit(SyncSuccess(
          syncedCount: 0,
          syncTime: syncTime,
          uploadedCount: 0,
          downloadedCount: 0,
        ));
        // Save success status to Hive
        await box.put('state', 'success');
        await box.put('lastSyncTime', syncTime.millisecondsSinceEpoch);
        await box.put('errorMessage', null);
        await box.put('pendingItems', 0);
        await box.put('syncedItems', localExpenses.length);
        await box.put('uploadedCount', 0);
        await box.put('downloadedCount', 0);
        return;
      }

      int currentItem = 0;

      // 1. Upload local items not present in remote with a 5s timeout per item
      for (var exp in toUpload) {
        await dbRef.child(exp.id).set({
          'title': exp.title,
          'amount': exp.amount,
          'date': exp.date.toIso8601String(),
          'category': exp.category.name,
          'note': exp.note,
        }).timeout(const Duration(seconds: 5));
        currentItem++;
        emit(SyncInProgress(
          progress: currentItem / totalItems,
          syncedItems: currentItem,
          pendingItems: totalItems - currentItem,
        ));
      }

      // 2. Download remote items not present in local
      for (var exp in toDownload) {
        await _expenseRepository.addExpense(exp);
        currentItem++;
        emit(SyncInProgress(
          progress: currentItem / totalItems,
          syncedItems: currentItem,
          pendingItems: totalItems - currentItem,
        ));
      }

      final syncTime = DateTime.now();
      final finalSyncedCount = localExpenses.length + toDownload.length;
      emit(SyncSuccess(
        syncedCount: totalItems,
        syncTime: syncTime,
        uploadedCount: toUpload.length,
        downloadedCount: toDownload.length,
      ));

      // Save success status to Hive
      await box.put('state', 'success');
      await box.put('lastSyncTime', syncTime.millisecondsSinceEpoch);
      await box.put('errorMessage', null);
      await box.put('pendingItems', 0);
      await box.put('syncedItems', finalSyncedCount);
      await box.put('uploadedCount', toUpload.length);
      await box.put('downloadedCount', toDownload.length);

    } catch (e, stackTrace) {
      print('Sync Error: $e');
      print(stackTrace);
      emit(SyncFailure(error: 'Sync failed: ${e.toString()}'));
      
      // Save failure status to Hive
      final box = await Hive.openBox(AppConstants.syncStatusBoxName);
      await box.put('state', 'error');
      await box.put('errorMessage', e.toString());
    }
  }
}
