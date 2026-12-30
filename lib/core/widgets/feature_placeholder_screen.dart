import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'status_badge.dart';

/// Shared placeholder screen used during Phase 1 so every route in GoRouter
/// is wired up and visually consistent before feature logic is implemented.
class FeaturePlaceholderScreen extends StatelessWidget {
  const FeaturePlaceholderScreen({
    required this.title,
    required this.description,
    required this.icon,
    required this.plannedPhase,
    this.highlights = const [],
    this.tone = StatusBadgeTone.info,
    this.showAppBar = true,
    super.key,
  });

  final String title;
  final String description;
  final IconData icon;
  final String plannedPhase;
  final List<String> highlights;
  final StatusBadgeTone tone;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final body = SafeArea(
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: AppSpacing.buttonBorderRadius,
                        ),
                        child: Icon(
                          icon,
                          color: theme.colorScheme.primary,
                          size: 28,
                        ),
                      ),
                      const Spacer(),
                      StatusBadge(
                        label: plannedPhase,
                        tone: tone,
                        icon: Icons.schedule_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(title, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Text(description, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ),
          if (highlights.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text('Planned Capabilities', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < highlights.length; i++) ...[
                    ListTile(
                      leading: Icon(
                        Icons.check_circle_outline_rounded,
                        color: theme.colorScheme.secondary,
                        size: 20,
                      ),
                      title: Text(
                        highlights[i],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (i < highlights.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
              borderRadius: AppSpacing.cardBorderRadius,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Phase 1 scaffold only. Backend, Firebase, and live '
                    'data integrations are intentionally deferred until later phases.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!showAppBar) return body;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );
  }
}
