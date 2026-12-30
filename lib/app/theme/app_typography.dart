import 'package:flutter/material.dart';

/// Builds a readable, high-contrast Material 3 [TextTheme] using the bundled
/// DM Sans family so text renders reliably offline during emergencies.
class AppTypography {
  AppTypography._();

  static TextTheme buildTextTheme({
    required Color primaryText,
    required Color secondaryText,
  }) {
    final base = Typography.material2021().englishLike.apply(fontFamily: 'DMSans');

    return base.copyWith(
      displaySmall: base.displaySmall?.copyWith(
        color: primaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        color: primaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        color: primaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleLarge: base.titleLarge?.copyWith(
        color: primaryText,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: base.titleMedium?.copyWith(
        color: primaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      titleSmall: base.titleSmall?.copyWith(
        color: primaryText,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        color: primaryText,
        height: 1.45,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        color: secondaryText,
        height: 1.45,
      ),
      bodySmall: base.bodySmall?.copyWith(
        color: secondaryText,
        height: 1.4,
      ),
      labelLarge: base.labelLarge?.copyWith(
        color: primaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelMedium: base.labelMedium?.copyWith(
        color: secondaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
      labelSmall: base.labelSmall?.copyWith(
        color: secondaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    );
  }
}
