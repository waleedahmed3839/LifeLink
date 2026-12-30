import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../auth_controller.dart';
import '../auth_validators.dart';
import '../widgets/auth_message_banner.dart';
import '../../../../core/brand/brand.dart';
import 'account_field.dart';
import 'entry_page.dart';

class AccountForm extends ConsumerStatefulWidget {
  const AccountForm({super.key, required this.register});
  final bool register;

  @override
  ConsumerState<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<AccountForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _feedback = GlobalKey();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authControllerProvider).isLoading) return;
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    final controller = ref.read(authControllerProvider.notifier);
    final ok = widget.register
        ? await controller.signUp(
            name: _name.text,
            email: _email.text,
            password: _password.text,
          )
        : await controller.signIn(email: _email.text, password: _password.text);
    // GoRouter handles successful sign-in and email verification.
    if (!mounted || ok) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final banner = _feedback.currentContext;
      if (banner != null) {
        Scrollable.ensureVisible(
          banner,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  void _navigate(String route) {
    FocusScope.of(context).unfocus();
    ref.read(authControllerProvider.notifier).clearMessages();
    if (route == AppRoutes.forgotPassword) {
      context.push(route);
    } else if (route == AppRoutes.onboarding) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(route);
      }
    } else {
      // Switching forms must not create a long history of login/signup pages.
      context.pushReplacement(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final signup = widget.register;
    final busy = state.isLoading;

    final heading = Text(
      signup ? 'Create account' : 'Welcome back',
      style: type(
        signup ? 33 : 39,
        tracking: -1.3,
        weight: FontWeight.w500,
        color: context.ink,
      ),
    );
    final back = IconButton(
      tooltip: 'Back',
      icon: const Icon(Icons.arrow_back_rounded, size: 29),
      alignment: Alignment.centerLeft,
      padding: EdgeInsets.zero,
      onPressed: busy ? null : () => _navigate(AppRoutes.onboarding),
    );
    return EntryPage(
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (signup) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    back,
                    Flexible(
                      child: FittedBox(fit: BoxFit.scaleDown, child: heading),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ] else ...[
                const SizedBox(height: 24),
                Align(alignment: Alignment.centerLeft, child: back),
                const SizedBox(height: 11),
                heading,
                const SizedBox(height: 4),
                Text(
                  'Sign in to your LifeLink account.',
                  style: type(18, color: context.secondaryInk, tracking: -.25),
                ),
                const SizedBox(height: 34),
              ],
              if (state.errorMessage != null ||
                  state.successMessage != null) ...[
                Semantics(
                  key: _feedback,
                  liveRegion: true,
                  child: AuthMessageBanner(
                    message: state.errorMessage ?? state.successMessage!,
                    type: state.errorMessage == null
                        ? AuthBannerType.success
                        : AuthBannerType.error,
                  ),
                ),
                const SizedBox(height: 17),
              ],
              if (signup) ...[
                AccountField(
                  compact: signup,
                  label: 'Full name',
                  hint: 'Enter your full name',
                  controller: _name,
                  enabled: !busy,
                  autofillHint: AutofillHints.name,
                  validate: AuthValidators.validateName,
                ),
                const SizedBox(height: 17),
              ],
              AccountField(
                compact: signup,
                label: 'Email address',
                hint: 'you@example.com',
                controller: _email,
                enabled: !busy,
                autofillHint: AutofillHints.email,
                validate: AuthValidators.validateEmail,
              ),
              SizedBox(height: signup ? 17 : 22),
              AccountField(
                compact: signup,
                label: 'Password',
                hint: signup ? 'At least 6 characters' : 'Enter your password',
                controller: _password,
                enabled: !busy,
                autofillHint: signup
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
                validate: signup
                    ? AuthValidators.validateNewPassword
                    : AuthValidators.validateLoginPassword,
                onDone: signup ? null : _submit,
              ),
              if (signup) ...[
                const SizedBox(height: 17),
                AccountField(
                  compact: signup,
                  label: 'Confirm password',
                  hint: 'Re-enter your password',
                  controller: _confirmation,
                  enabled: !busy,
                  autofillHint: AutofillHints.newPassword,
                  validate: (value) => AuthValidators.validateConfirmPassword(
                    value,
                    _password.text,
                  ),
                  onDone: _submit,
                ),
                const SizedBox(height: 30),
              ] else ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () => _navigate(AppRoutes.forgotPassword),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      textStyle: type(16, weight: FontWeight.w500),
                      foregroundColor: context.linkColor,
                    ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 17),
              ],
              PrimaryAction(
                signup ? 'Register' : 'Sign in',
                onPressed: _submit,
                busy: busy,
              ),
              const SizedBox(height: 9),
              AccountLink(
                signup ? 'Already have an account?' : 'Don’t have an account?',
                signup ? 'Sign in' : 'Register',
                busy
                    ? null
                    : () => _navigate(
                        signup ? AppRoutes.login : AppRoutes.signUp,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
