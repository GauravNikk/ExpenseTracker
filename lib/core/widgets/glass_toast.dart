import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/app_colors.dart';

class GlassToast {
  static void show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color color,
    String? title,
  }) {
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
        content: ClipRRect(
          borderRadius: BorderRadius.circular(16.r),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.light
                    ? Colors.white.withOpacity(0.85)
                    : Colors.black.withOpacity(0.75),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: color.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 20.sp),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (title != null)
                          Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.sp,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        Text(
                          message,
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: theme.colorScheme.onSurface.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static void success(BuildContext context, String message, {String? title}) {
    show(
      context,
      message: message,
      title: title ?? 'Success',
      icon: Icons.check_circle_outline,
      color: AppColors.success,
    );
  }

  static void error(BuildContext context, String message, {String? title}) {
    show(
      context,
      message: message,
      title: title ?? 'Error',
      icon: Icons.error_outline,
      color: AppColors.error,
    );
  }

  static void info(BuildContext context, String message, {String? title}) {
    show(
      context,
      message: message,
      title: title ?? 'Info',
      icon: Icons.info_outline,
      color: AppColors.primary,
    );
  }

  static void warning(BuildContext context, String message, {String? title}) {
    show(
      context,
      message: message,
      title: title ?? 'Warning',
      icon: Icons.warning_amber_outlined,
      color: AppColors.warning,
    );
  }
}
