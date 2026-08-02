import 'package:flutter/material.dart';

abstract class AppColors {

  /// Primary Emerald Green (Growth, Money, Accent)
  static const Color primary = Color(0xFF10B981);
  static const Color primaryLight = Color(0xFF34D399);
  static const Color primaryDark = Color(0xFF059669);

  /// Deep Slate / Charcoal Navy (Structure, Top Bar, Card Surfaces)
  static const Color secondary = Color(0xFF0F172A);
  static const Color secondaryLight = Color(0xFF1E293B);
  static const Color secondaryDark = Color(0xFF020617);

  /// Accent Lime/Mint highlight
  static const Color accent = Color(0xFF6EE7B7);


  // 2. COMMON NEUTRALS
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  /// Grayscale Spectrum
  static const Color gray50 = Color(0xFFF8FAFC);
  static const Color gray100 = Color(0xFFF1F5F9);
  static const Color gray200 = Color(0xFFE2E8F0);
  static const Color gray300 = Color(0xFFCBD5E1);
  static const Color gray400 = Color(0xFF94A3B8);
  static const Color gray500 = Color(0xFF64748B);
  static const Color gray600 = Color(0xFF475569);
  static const Color gray700 = Color(0xFF334155);
  static const Color gray800 = Color(0xFF1E293B);
  static const Color gray900 = Color(0xFF0F172A);

  // 3. BACKGROUND & CARD COLORS
  /// Scaffold Backgrounds
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color backgroundDark = Color(0xFF0F172A);

  /// Card Surfaces
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1E293B);

  /// Default Divider / Border Color
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderDark = Color(0xFF334155);

  // ==========================================
  // 4. STATUS & SEMANTIC COLORS
  // ==========================================
  /// Success (Income / positive balance)
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color successDark = Color(0xFF065F46);

  /// Error / Danger (Expense / over budget)
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color errorDark = Color(0xFF991B1B);

  /// Info
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);
  static const Color infoDark = Color(0xFF1E40AF);

  /// Warning
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color warningDark = Color(0xFF92400E);

  // 5. SHIMMER EFFECT COLORS (Skeleton Loader)
  /// Light Mode Shimmer
  static const Color shimmerBaseLight = Color(0xFFE2E8F0);
  static const Color shimmerHighlightLight = Color(0xFFF8FAFC);

  /// Dark Mode Shimmer
  static const Color shimmerBaseDark = Color(0xFF1E293B);
  static const Color shimmerHighlightDark = Color(0xFF334155);

  // ==========================================
  // 6. TRANSPARENT & OVERLAY COLORS
  // ==========================================
  static const Color transparent = Colors.transparent;

  /// Black Overlays (Modal Backdrops, Dimming)
  static const Color black10 = Color(0x1A000000);
  static const Color black20 = Color(0x33000000);
  static const Color black50 = Color(0x80000000);
  static const Color black75 = Color(0xBF000000);

  /// White Overlays
  static const Color white10 = Color(0x1AFFFFFF);
  static const Color white20 = Color(0x33FFFFFF);
  static const Color white50 = Color(0x80FFFFFF);
  static const Color white75 = Color(0xBFFFFFFF);

  /// Primary Tint Overlays
  static const Color primary10 = Color(0x1A10B981);
  static const Color primary20 = Color(0x3310B981);

  // 7. DASHBOARD CUSTOM THEME COLORS
  static const Color monthlySpentCardBg = Color(0xFFFFFBEB);
  static const Color monthlySpentIconBg = Color(0xFFFEF3C7);
  static const Color weeklySpentCardBg = Color(0xFFEFF6FF);
  static const Color weeklySpentIconBg = Color(0xFFDBEAFE);
  static const Color txCountCardBg = Color(0xFFFEF2F2);
  static const Color txCountIconBg = Color(0xFFFEE2E2);
  
  static const Color weeklyProgressStart = Color(0xFF6366F1);
  static const Color weeklyProgressEnd = Color(0xFF4F46E5);
  
  static const Color smartInsightBlue = Color(0xFF2196F3);
  static const Color smartInsightDarkBlue = Color(0xFF1976D2);
}