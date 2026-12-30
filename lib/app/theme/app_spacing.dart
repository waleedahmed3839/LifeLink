import 'package:flutter/widgets.dart';

/// Consistent spacing, padding, and border-radius tokens across LifeLink.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: md,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);

  static const BorderRadius cardBorderRadius = BorderRadius.all(
    Radius.circular(radiusLg),
  );
  static const BorderRadius buttonBorderRadius = BorderRadius.all(
    Radius.circular(radiusMd),
  );
  static const BorderRadius badgeBorderRadius = BorderRadius.all(
    Radius.circular(999),
  );
}
