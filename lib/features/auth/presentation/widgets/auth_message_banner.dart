import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

enum AuthBannerType { error, success }

/// Inline status banner for validation, auth errors, and confirmation notices.
class AuthMessageBanner extends StatelessWidget {
  const AuthMessageBanner({
    required this.message,
    required this.type,
    super.key,
  });

  final String message;
  final AuthBannerType type;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = context.statusColors;

    final (background, foreground, icon) = switch (type) {
      AuthBannerType.error => (
          status.criticalContainer,
          status.critical,
          Icons.error_outline_rounded,
        ),
      AuthBannerType.success => (
          status.safeContainer,
          status.safe,
          Icons.check_circle_outline_rounded,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppSpacing.buttonBorderRadius,
        border: Border.all(color: foreground.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
