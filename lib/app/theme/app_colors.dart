import 'package:flutter/material.dart';

/// Brand and semantic color tokens for LifeLink.
///
/// Designed for high contrast, calm clarity under stress, and full
/// light/dark mode accessibility.
class AppColors {
  AppColors._();

  // Brand colors
  static const Color primaryLight = Color(0xFFDB0021); // Emergency Crimson
  static const Color primaryDark = Color(0xFFFF6B6B);
  static const Color secondaryLight = Color(0xFF1E3A5F); // Dispatch Navy
  static const Color secondaryDark = Color(0xFF8AB4F8);

  // Neutral surfaces — Light mode
  static const Color lightBackground = Color(0xFFECF5FD);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEDF1F7);
  static const Color lightBorder = Color(0xFFDCE3EC);
  static const Color lightTextPrimary = Color(0xFF0D1D36);
  static const Color lightTextSecondary = Color(0xFF435773);

  // Neutral surfaces — Dark mode
  static const Color darkBackground = Color(0xFF132334);
  static const Color darkSurface = Color(0xFF203548);
  static const Color darkSurfaceVariant = Color(0xFF293E52);
  static const Color darkBorder = Color(0xFF435F76);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFFBACDDF);

  // Semantic status colors
  static const Color safeLight = Color(0xFF15803D);
  static const Color safeDark = Color(0xFF4ADE80);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color infoLight = Color(0xFF0369A1);
  static const Color infoDark = Color(0xFF38BDF8);
  static const Color criticalLight = Color(0xFFDC2626);
  static const Color criticalDark = Color(0xFFF87171);
}

/// Custom Material 3 [ThemeExtension] for emergency status colors so widgets
/// can read `context.statusColors.safe` without hardcoding hex values.
@immutable
class LifeLinkStatusColors extends ThemeExtension<LifeLinkStatusColors> {
  const LifeLinkStatusColors({
    required this.safe,
    required this.safeContainer,
    required this.warning,
    required this.warningContainer,
    required this.info,
    required this.infoContainer,
    required this.critical,
    required this.criticalContainer,
    required this.border,
  });

  final Color safe;
  final Color safeContainer;
  final Color warning;
  final Color warningContainer;
  final Color info;
  final Color infoContainer;
  final Color critical;
  final Color criticalContainer;
  final Color border;

  static const LifeLinkStatusColors light = LifeLinkStatusColors(
    safe: AppColors.safeLight,
    safeContainer: Color(0xFFDCFCE7),
    warning: AppColors.warningLight,
    warningContainer: Color(0xFFFEF3C7),
    info: AppColors.infoLight,
    infoContainer: Color(0xFFE0F2FE),
    critical: AppColors.criticalLight,
    criticalContainer: Color(0xFFFEE2E2),
    border: AppColors.lightBorder,
  );

  static const LifeLinkStatusColors dark = LifeLinkStatusColors(
    safe: AppColors.safeDark,
    safeContainer: Color(0xFF103320),
    warning: AppColors.warningDark,
    warningContainer: Color(0xFF3A2A0A),
    info: AppColors.infoDark,
    infoContainer: Color(0xFF0C2D42),
    critical: AppColors.criticalDark,
    criticalContainer: Color(0xFF3D1418),
    border: AppColors.darkBorder,
  );

  @override
  LifeLinkStatusColors copyWith({
    Color? safe,
    Color? safeContainer,
    Color? warning,
    Color? warningContainer,
    Color? info,
    Color? infoContainer,
    Color? critical,
    Color? criticalContainer,
    Color? border,
  }) {
    return LifeLinkStatusColors(
      safe: safe ?? this.safe,
      safeContainer: safeContainer ?? this.safeContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      info: info ?? this.info,
      infoContainer: infoContainer ?? this.infoContainer,
      critical: critical ?? this.critical,
      criticalContainer: criticalContainer ?? this.criticalContainer,
      border: border ?? this.border,
    );
  }

  @override
  LifeLinkStatusColors lerp(ThemeExtension<LifeLinkStatusColors>? other, double t) {
    if (other is! LifeLinkStatusColors) return this;
    return LifeLinkStatusColors(
      safe: Color.lerp(safe, other.safe, t)!,
      safeContainer: Color.lerp(safeContainer, other.safeContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      criticalContainer: Color.lerp(criticalContainer, other.criticalContainer, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

/// Convenience getter for accessing LifeLink semantic colors cleanly.
extension LifeLinkThemeContextX on BuildContext {
  LifeLinkStatusColors get statusColors =>
      Theme.of(this).extension<LifeLinkStatusColors>() ??
      LifeLinkStatusColors.light;
}
