import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/brand/brand.dart';
import '../../auth/domain/auth_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/profile_actions.dart';
import '../../auth/presentation/user_profile_controller.dart';
import 'profile_avatar.dart';
import 'profile_options.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).asData?.value;
    final record = ref.watch(userProfileProvider);
    final data = record.asData?.value;
    final profile = data?.uid == user?.uid ? data : null;
    final name =
        profile?.effectiveName ?? user?.effectiveName ?? 'LifeLink User';
    final authAction = ref.watch(authControllerProvider);
    final profileAction = ref.watch(userProfileControllerProvider);
    final busy = authAction.isLoading || profileAction.isLoading;
    final error = profileAction.errorMessage ?? authAction.errorMessage;

    void edit() {
      if (profile == null || user == null) {
        context.push(AppRoutes.account);
      } else {
        editDisplayName(context, ref, uid: user.uid, currentName: name);
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.dim
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 492),
              child: LayoutBuilder(
                builder: (ctx, box) {
                  final padding = (box.maxWidth * .037).clamp(13.0, 21.0);
                  final roomy = (box.maxHeight - 690).clamp(0.0, 80.0) / 80;
                  final top = math.max(
                    MediaQuery.paddingOf(ctx).top + 8,
                    (box.maxHeight - 645).clamp(24.0, 51.0),
                  );
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(padding, top, padding, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: BrandHeader(
                            trailing: IconButton.filled(
                              tooltip: 'Account settings',
                              style: IconButton.styleFrom(
                                fixedSize: const Size.square(46),
                                foregroundColor: context.ink,
                                backgroundColor: context.dim
                                    ? const Color(0xff44596e)
                                    : const Color(0xffcce4f6),
                              ),
                              onPressed: () => context.push(AppRoutes.account),
                              icon: const Icon(
                                Icons.settings_outlined,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 12, 8, 10),
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Profile',
                              style: type(
                                36,
                                color: context.ink,
                                tracking: -1.2,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        _IdentityCard(
                          uid: user?.uid,
                          name: name,
                          onEdit: busy ? null : edit,
                        ),
                        if (user?.emailVerified == true &&
                            profile?.role == UserRole.responder)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Material(
                              color: midnight,
                              borderRadius: BorderRadius.circular(18),
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                onTap: () => context.push(AppRoutes.responder),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                leading: const Icon(
                                  Icons.health_and_safety_outlined,
                                  color: Colors.white,
                                ),
                                title: Text(
                                  'Responder dashboard',
                                  style: type(
                                    17,
                                    color: Colors.white,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        if (user?.emailVerified == true &&
                            profile?.role == UserRole.admin)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: FilledButton.icon(
                              onPressed: () => context.push(AppRoutes.admin),
                              icon: const Icon(
                                Icons.admin_panel_settings_outlined,
                              ),
                              label: const Text('Admin dashboard'),
                            ),
                          ),
                        if (error != null)
                          Semantics(
                            liveRegion: true,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    error,
                                    style: type(15, color: context.linkColor),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Dismiss',
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    ref
                                        .read(
                                          userProfileControllerProvider
                                              .notifier,
                                        )
                                        .clearMessages();
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .clearMessages();
                                  },
                                ),
                              ],
                            ),
                          ),
                        if (record.hasError)
                          TextButton.icon(
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry profile sync'),
                            onPressed: () =>
                                ref.invalidate(userProfileProvider),
                          ),
                        SizedBox(height: 14 + 6 * roomy),
                        const ProfileShortcuts(),
                        SizedBox(height: 16 + 6 * roomy),
                        ProfileOptions(rowHeight: 46 + 6 * roomy),
                        SizedBox(height: 9 + 5 * roomy),
                        Center(
                          child: TextButton.icon(
                            onPressed: busy
                                ? null
                                : () => confirmSignOut(context, ref),
                            style: TextButton.styleFrom(
                              foregroundColor: context.dim
                                  ? const Color(0xffff5267)
                                  : crimson,
                              minimumSize: const Size(124, 48),
                              textStyle: type(
                                17,
                                weight: FontWeight.w500,
                                tracking: -.25,
                              ),
                            ),
                            icon: const Icon(Icons.logout_rounded, size: 23),
                            label: const Text('Sign out'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.uid,
    required this.name,
    required this.onEdit,
  });
  final String? uid;
  final String name;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 360;
    return ProfilePanel(
      color: context.dim ? const Color(0xff1d3246) : const Color(0xffedf6ff),
      child: CustomPaint(
        painter: _IdentityLines(context.dim, narrow),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            narrow ? 12 : 16,
            16,
            narrow ? 27 : 56,
            16,
          ),
          child: Row(
            children: [
              ProfileAvatar(uid: uid, name: name),
              SizedBox(width: narrow ? 10 : 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type(
                        21,
                        color: context.ink,
                        weight: FontWeight.w600,
                        tracking: -.55,
                      ),
                    ),
                    const SizedBox(height: 2),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.only(left: 1, right: 4),
                        minimumSize: const Size(0, 42),
                        foregroundColor: context.ink,
                        textStyle: type(17, tracking: -.3),
                      ),
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      label: const Text('Edit profile'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IdentityLines extends CustomPainter {
  const _IdentityLines(this.dark, this.narrow);
  final bool dark;
  final bool narrow;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .75
      ..color = dark ? const Color(0xff426589) : const Color(0xffa1c9f5);
    final h = size.height;
    for (var i = 0; i < (narrow ? 4 : 7); i++) {
      final x = size.width - (narrow ? 14 : 44) + 8.5 * i;
      canvas.drawPath(
        Path()
          ..moveTo(x + 5, -2)
          ..cubicTo(x - 46, h * .44, x + 32, h * .56, x + 2, h + 2),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_IdentityLines old) =>
      old.dark != dark || old.narrow != narrow;
}
