import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tracker/core/constants/app_colors.dart';
import 'package:tracker/presentation/bloc/sync_bloc/sync_bloc.dart';
import 'package:tracker/presentation/bloc/sync_bloc/sync_event.dart';
import 'package:tracker/presentation/bloc/sync_bloc/sync_state.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_bloc.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_event.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_state.dart';
import 'package:tracker/presentation/bloc/auth_bloc/auth_event.dart';

class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = context.watch<AuthBloc>().state;

    if (authState is AuthBypassed) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            'Sync Status',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: theme.scaffoldBackgroundColor,
          foregroundColor: theme.colorScheme.onSurface,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.menu, color: theme.colorScheme.onSurface, size: 24.sp),
            onPressed: () {
              ZoomDrawer.of(context)?.toggle();
            },
          ),
        ),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.sync_disabled_outlined,
                  size: 80.sp,
                  color: theme.colorScheme.onSurface.withOpacity(0.3),
                ),
                SizedBox(height: 24.h),
                Text(
                  'Syncing is Disabled for Guests',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  'Log in to synchronize your local receipts and expenses securely with the cloud.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 32.h),
                SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.read<AuthBloc>().add(ShowLoginEvent());
                    },
                    icon: Icon(Icons.login, size: 20.sp),
                    label: Text(
                      'Log In Now',
                      style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Sync Status',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.menu, color: theme.colorScheme.onSurface, size: 24.sp),
          onPressed: () {
            ZoomDrawer.of(context)?.toggle();
          },
        ),
      ),
      body: BlocListener<SyncBloc, SyncState>(
        listener: (context, state) {
          if (state is SyncSuccess) {
            context.read<ExpenseBloc>().add(LoadExpensesEvent());
          }
        },
        child: BlocBuilder<SyncBloc, SyncState>(
          builder: (context, state) {
            if (state is SyncInProgress) {
              return _buildSyncInProgress(context, state);
            } else if (state is SyncSuccess) {
              return _buildSyncSuccess(context, state);
            } else if (state is SyncFailure) {
              return _buildSyncFailure(context, state);
            } else if (state is SyncStatusLoaded) {
              return _buildSyncStatus(context, state);
            }

            return _buildSyncIdle(context);
          },
        ),
      ),
    );
  }

  Widget _buildSyncInProgress(BuildContext context, SyncInProgress state) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
            ),
            SizedBox(height: 24.h),
            Text(
              'Syncing... ${(state.progress * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              '${state.syncedItems} of ${state.pendingItems + state.syncedItems} items synced',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 24.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(6.r),
              child: LinearProgressIndicator(
                value: state.progress,
                minHeight: 8.h,
                backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncSuccess(BuildContext context, SyncSuccess state) {
    final theme = Theme.of(context);
    final isNoNew = state.syncedCount == 0;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isNoNew ? Icons.cloud_done : Icons.check_circle, 
              color: AppColors.success, 
              size: 80.sp,
            ),
            SizedBox(height: 24.h),
            Text(
              isNoNew ? 'Fully Synchronized!' : 'Sync Complete!',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              isNoNew ? 'No new items to sync.' : '${state.syncedCount} items synced successfully.',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14.sp,
              ),
            ),
            if (!isNoNew) ...[
              SizedBox(height: 16.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: theme.colorScheme.primary.withOpacity(0.2)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Uploaded to Server:',
                          style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.onSurface.withOpacity(0.7), fontWeight: FontWeight.w500),
                        ),
                        Text(
                          '${state.uploadedCount}',
                          style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Saved Local Device:',
                          style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.onSurface.withOpacity(0.7), fontWeight: FontWeight.w500),
                        ),
                        Text(
                          '${state.downloadedCount}',
                          style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 16.h),
            Text(
              'Last synced: ${_formatDate(state.syncTime)}',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.4),
                fontSize: 12.sp,
              ),
            ),
            SizedBox(height: 32.h),
            SizedBox(
              width: 200.w,
              child: ElevatedButton(
                onPressed: () {
                  context.read<SyncBloc>().add(const StartSyncEvent(isManual: true));
                },
                child: const Text('Sync Again'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncFailure(BuildContext context, SyncFailure state) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: AppColors.error, size: 80.sp),
            SizedBox(height: 24.h),
            Text(
              'Sync Failed',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              state.error,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14.sp,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32.h),
            SizedBox(
              width: 200.w,
              child: ElevatedButton(
                onPressed: () {
                  context.read<SyncBloc>().add(const StartSyncEvent(isManual: true));
                },
                child: const Text('Retry Sync'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncStatus(BuildContext context, SyncStatusLoaded state) {
    final theme = Theme.of(context);
    final status = state.status;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              status.isError ? Icons.error_outline : Icons.sync,
              size: 80.sp,
              color: status.isError ? AppColors.error : AppColors.primary,
            ),
            SizedBox(height: 24.h),
            Text(
              'Sync Status',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 24.h),
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildStatusRow(context, 'State', status.state.name.toUpperCase()),
                  const Divider(),
                  if (status.lastSyncTime != null) ...[
                    _buildStatusRow(context, 'Last Sync', _formatDate(status.lastSyncTime!)),
                    const Divider(),
                  ],
                  _buildStatusRow(context, 'Synced to Server', status.uploadedCount.toString()),
                  const Divider(),
                  _buildStatusRow(context, 'Downloaded & Saved Local', status.downloadedCount.toString()),
                  const Divider(),
                  _buildStatusRow(context, 'Synced Items (Total)', status.syncedItems.toString()),
                  if (status.isError) ...[
                    const Divider(),
                    _buildStatusRow(context, 'Error', status.errorMessage ?? 'Unknown error'),
                  ],
                ],
              ),
            ),
            SizedBox(height: 32.h),
            SizedBox(
              width: 200.w,
              child: ElevatedButton(
                onPressed: () {
                  context.read<SyncBloc>().add(const StartSyncEvent(isManual: true));
                },
                child: const Text('Start Sync'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncIdle(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sync, size: 80.sp, color: AppColors.gray400),
            SizedBox(height: 24.h),
            Text(
              'Ready to Sync',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Your expenses are ready to be synced to the cloud',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14.sp,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32.h),
            SizedBox(
              width: 200.w,
              child: ElevatedButton(
                onPressed: () {
                  context.read<SyncBloc>().add(const StartSyncEvent(isManual: true));
                },
                child: const Text('Start Sync'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
                fontSize: 14.sp,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
