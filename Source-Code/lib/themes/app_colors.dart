import 'package:flutter/material.dart';

/// Spacing and border-radius constants shared across all ParkSpot screens.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  static const double cardRadius = 16;
  static const double controlRadius = 12;
  static const double badgeRadius = 999;
}

/// Centralized, accessible blue-based color palette for ParkSpot.
///
/// Provides coordinated light and dark semantic colors so screens and widgets
/// stay visually consistent without duplicating hardcoded hex values.
class AppColors {
  AppColors._();

  // Brand blue palette.
  static const Color primaryBlue = Color(0xFF1565C0);
  static const Color primaryBlueDark = Color(0xFF60A5FA);
  static const Color secondarySky = Color(0xFF0284C7);
  static const Color secondarySkyDark = Color(0xFF38BDF8);

  // Neutral surfaces.
  static const Color lightBackground = Color(0xFFF4F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF131C2E);

  // Semantic accent colors.
  static const Color availableAccentLight = Color(0xFF047857);
  static const Color availableAccentDark = Color(0xFF34D399);
  static const Color limitedAccentLight = Color(0xFFB45309);
  static const Color limitedAccentDark = Color(0xFFFBBF24);
  static const Color fullAccentLight = Color(0xFFB91C1C);
  static const Color fullAccentDark = Color(0xFFF87171);
  static const Color completedAccentLight = Color(0xFF1D4ED8);
  static const Color completedAccentDark = Color(0xFF93C5FD);

  /// Returns accessible (background, foreground) colors for a status label.
  static (Color background, Color foreground) statusBadgeColors(
    BuildContext context,
    String status,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (status.toLowerCase()) {
      'available' || 'active' => isDark
          ? (const Color(0xFF064E3B), const Color(0xFFA7F3D0))
          : (const Color(0xFFD1FAE5), const Color(0xFF065F46)),
      'limited' => isDark
          ? (const Color(0xFF78350F), const Color(0xFFFDE68A))
          : (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
      'completed' => isDark
          ? (const Color(0xFF1E3A8A), const Color(0xFFBFDBFE))
          : (const Color(0xFFDBEAFE), const Color(0xFF1E40AF)),
      _ => isDark
          ? (const Color(0xFF7F1D1D), const Color(0xFFFECACA))
          : (const Color(0xFFFEE2E2), const Color(0xFF991B1B)),
    };
  }

  /// Returns a high-contrast accent color for markers, icons, and progress bars.
  static Color statusAccent(BuildContext context, String status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (status.toLowerCase()) {
      'available' || 'active' =>
        isDark ? availableAccentDark : availableAccentLight,
      'limited' => isDark ? limitedAccentDark : limitedAccentLight,
      'completed' => isDark ? completedAccentDark : completedAccentLight,
      _ => isDark ? fullAccentDark : fullAccentLight,
    };
  }

  /// Standard subtle border side matching the active theme brightness.
  static BorderSide cardBorder(BuildContext context) {
    return BorderSide(
      color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.75),
    );
  }
}
