import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/brand/brand.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/auth_user.dart';
import '../domain/profile_failure.dart';
import '../domain/user_profile.dart';
import 'auth_controller.dart';
import 'profile_actions.dart';
import 'user_profile_controller.dart';
import 'widgets/auth_message_banner.dart';

/// Account & Security screen displaying both Firebase Authentication status and
/// the Cloud Firestore user profile (`users/{uid}`).
class AuthScreen extends ConsumerWidget {
  const AuthScreen({super.key});

  String _formatDate(DateTime? date) {
    if (date == null) return 'Pending sync';
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authStateProvider).asData?.value;
    final profileAsync = ref.watch(userProfileProvider);
    final authAction = ref.watch(authControllerProvider);
    final profileAction = ref.watch(userProfileControllerProvider);
    final theme = Theme.of(context);

    final data = profileAsync.asData?.value;
    final profile = data?.uid == authUser?.uid ? data : null;
    final effectiveName =
        profile?.effectiveName ?? authUser?.effectiveName ?? 'LifeLink User';
    final effectiveEmail = profile?.email.isNotEmpty == true
        ? profile!.email
        : (authUser?.email ?? '');
    final effectiveRole = profile?.role ?? UserRole.user;

    final profileError = profileAsync.hasError
        ? (profileAsync.error is ProfileFailure
              ? (profileAsync.error! as ProfileFailure).message
              : 'Unable to load your Cloud Firestore profile right now.')
        : null;

    final isBusy = authAction.isLoading || profileAction.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account & Security'),
        actions: const [ThemeSwitch(), SizedBox(width: 12)],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            if (authAction.errorMessage != null) ...[
              AuthMessageBanner(
                message: authAction.errorMessage!,
                type: AuthBannerType.error,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (profileAction.errorMessage != null) ...[
              AuthMessageBanner(
                message: profileAction.errorMessage!,
                type: AuthBannerType.error,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (profileError != null) ...[
              AuthMessageBanner(
                message: profileError,
                type: AuthBannerType.error,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (authAction.successMessage != null) ...[
              AuthMessageBanner(
                message: authAction.successMessage!,
                type: AuthBannerType.success,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (profileAction.successMessage != null) ...[
              AuthMessageBanner(
                message: profileAction.successMessage!,
                type: AuthBannerType.success,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            Icons.person_outline_rounded,
                            size: 28,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                effectiveName,
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: AppSpacing.xs / 2),
                              Text(
                                effectiveEmail,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        if (profile != null && authUser != null)
                          IconButton(
                            tooltip: 'Edit Display Name',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: isBusy
                                ? null
                                : () => editDisplayName(
                                    context,
                                    ref,
                                    uid: authUser.uid,
                                    currentName: profile.effectiveName,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        StatusBadge(
                          label: effectiveRole.label,
                          tone: StatusBadgeTone.info,
                          icon: Icons.badge_outlined,
                        ),
                        StatusBadge(
                          label: (authUser?.emailVerified ?? false)
                              ? 'Email Verified'
                              : 'Email Unverified',
                          tone: (authUser?.emailVerified ?? false)
                              ? StatusBadgeTone.safe
                              : StatusBadgeTone.warning,
                          icon: (authUser?.emailVerified ?? false)
                              ? Icons.verified_outlined
                              : Icons.warning_amber_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _ProfileDetailsCard(
              profileAsync: profileAsync,
              authUser: authUser,
              isBusy: isBusy,
              formatDate: _formatDate,
              onCreateProfile: authUser == null
                  ? null
                  : () {
                      ref
                          .read(userProfileControllerProvider.notifier)
                          .ensureProfileExists(authUser);
                    },
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Column(
                children: [
                  const ListTile(
                    leading: Icon(Icons.security_outlined),
                    title: Text('Account Role Protection'),
                    subtitle: Text(
                      'All new accounts default to the standard User role. '
                      'Role, email, UID, and creation time cannot be changed '
                      'from the client.',
                    ),
                  ),
                  if (authUser != null && !authUser.emailVerified) ...[
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.mark_email_read_outlined),
                      title: const Text('Resend Verification Email'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: isBusy
                          ? null
                          : () {
                              ref
                                  .read(authControllerProvider.notifier)
                                  .resendVerificationEmail();
                            },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: isBusy ? null : () => confirmSignOut(context, ref),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign Out'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDetailsCard extends StatelessWidget {
  const _ProfileDetailsCard({
    required this.profileAsync,
    required this.authUser,
    required this.isBusy,
    required this.formatDate,
    required this.onCreateProfile,
  });

  final AsyncValue<UserProfile?> profileAsync;
  final AuthUser? authUser;
  final bool isBusy;
  final String Function(DateTime?) formatDate;
  final VoidCallback? onCreateProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (profileAsync.isLoading && !profileAsync.hasValue) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final data = profileAsync.asData?.value;
    final profile = data?.uid == authUser?.uid ? data : null;
    if (profile == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    color: theme.colorScheme.secondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Cloud Profile Not Found',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'No Cloud Firestore profile document exists for this account '
                'yet. You can create it now with default User access.',
                style: theme.textTheme.bodySmall,
              ),
              if (authUser != null && onCreateProfile != null) ...[
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: isBusy ? null : onCreateProfile,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Create Profile Record'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Display Name'),
            subtitle: Text(profile.effectiveName),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.fingerprint_rounded),
            title: const Text('Account ID'),
            subtitle: Text(profile.uid, style: theme.textTheme.bodySmall),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.schedule_outlined),
            title: const Text('Member Since'),
            subtitle: Text(formatDate(profile.createdAt)),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.update_outlined),
            title: const Text('Last Updated'),
            subtitle: Text(formatDate(profile.updatedAt)),
          ),
        ],
      ),
    );
  }
}
