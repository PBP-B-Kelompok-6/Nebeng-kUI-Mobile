import 'package:material_ui/material_ui.dart';

/// Warna dan ukuran bersama halaman Profil & Reward.
/// Nilai warna diambil dari desain/web Nebeng-kUI.
abstract final class ProfileColors {
  static const Color primary = Color(0xFF5C00E6);
  static const Color primaryDark = Color(0xFF4A00BD);
  static const Color primarySoft = Color(0xFFF3F0FF);
  static const Color primaryBorder = Color(0xFFD8CCFF);
  static const Color badgeBackground = Color(0xFFEDE9FE);
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Color(0xFFFDFBFF);
  static const Color border = Color(0xFFEAEAEA);
  static const Color text = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textSoft = Color(0xFF9CA3AF);
  static const Color success = Color(0xFF047857);
  static const Color teal = Color(0xFF0A6B6B);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEE2E2);
}

abstract final class ProfileSizes {
  static const double sidebarWidth = 260;
  static const double contentMaxWidth = 960;
  static const double pagePadding = 28;
  static const double cardRadius = 20;
  static const double cardBorderRadius = 16;
  static const double wideBreakpoint = 1000;
}
