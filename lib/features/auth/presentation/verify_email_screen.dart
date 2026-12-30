import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_spacing.dart';
import 'auth_controller.dart';
import 'widgets/auth_message_banner.dart';
import 'widgets/auth_scaffold.dart';

/// Shown when a user is signed in with Firebase Auth but has not yet verified
/// their email address.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  Timer? _cooldownTimer;
  int _resendCooldownSeconds = 0;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldownSeconds = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _resendCooldownSeconds = 0);
      } else {
        setState(() => _resendCooldownSeconds -= 1);
      }
    });
  }

  Future<void> _resendEmail() async {
    final sent = await ref
        .read(authControllerProvider.notifier)
        .resendVerificationEmail();
    if (sent && mounted) {
      _startCooldown();
    }
  }

  Future<void> _checkVerified() async {
    await ref.read(authControllerProvider.notifier).checkEmailVerified();
  }

  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final user = ref.watch(authStateProvider).asData?.value;
    final theme = Theme.of(context);

    final canResend = !authState.isLoading && _resendCooldownSeconds == 0;

    return AuthScaffold(
      title: 'Verify Your Email',
      subtitle: 'One quick step to keep your LifeLink account secure.',
      footer: Center(
        child: TextButton.icon(
          onPressed: authState.isLoading ? null : _signOut,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Sign Out & Use Another Account'),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (authState.errorMessage != null) ...[
            AuthMessageBanner(
              message: authState.errorMessage!,
              type: AuthBannerType.error,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (authState.successMessage != null) ...[
            AuthMessageBanner(
              message: authState.successMessage!,
              type: AuthBannerType.success,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.45),
              borderRadius: AppSpacing.buttonBorderRadius,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.mark_email_unread_outlined,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification link sent to',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xs / 2),
                      Text(
                        user?.email ?? 'your email address',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Open the link in your inbox (check spam if you do not see it), '
            'then tap the button below to continue.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: authState.isLoading ? null : _checkVerified,
            icon: authState.isLoading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.verified_outlined),
            label: const Text("I've Verified My Email"),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: canResend ? _resendEmail : null,
            icon: const Icon(Icons.send_outlined),
            label: Text(
              _resendCooldownSeconds > 0
                  ? 'Resend Email (${_resendCooldownSeconds}s)'
                  : 'Resend Verification Email',
            ),
          ),
        ],
      ),
    );
  }
}
