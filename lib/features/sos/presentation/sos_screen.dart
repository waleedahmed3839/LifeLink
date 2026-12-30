import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/brand/artwork.dart';
import '../../../core/brand/brand.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/user_profile_controller.dart';
import '../../map/domain/location_reading.dart';
import '../../map/presentation/location_controller.dart';
import '../../profile/presentation/profile_avatar.dart';
import 'widgets/help_sheet.dart';
import 'widgets/sos_button.dart';

class SosScreen extends ConsumerWidget {
  const SosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authStateProvider).asData?.value;
    final profile = ref.watch(userProfileProvider).asData?.value;
    final name = profile != null && profile.uid == account?.uid
        ? profile.effectiveName
        : account?.effectiveName ?? 'LifeLink User';
    final first = name.trim().split(RegExp(r'\s+')).first.characters;
    final short = first.length > 16 ? '${first.take(15)}…' : first.toString();
    final fix = ref.watch(locationProvider);
    final ready = fix.validAt(DateTime.now());

    void position() {
      if (ready ||
          fix.status == FixStatus.off ||
          fix.status == FixStatus.blocked) {
        context.go(AppRoutes.map);
      } else {
        ref.read(locationProvider.notifier).locate();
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
                builder: (context, box) {
                  final width = box.maxWidth;
                  final padding = (width * .04).clamp(14.0, 21.0);
                  final scale = (width / 384).clamp(.82, 1.18);
                  final top = math.max(
                    MediaQuery.paddingOf(context).top + 8,
                    51 * scale,
                  );
                  final panelHeight = (box.maxHeight - top - 340 * scale).clamp(
                    222 * scale,
                    336 * scale,
                  );
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(padding, top, padding, 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: BrandHeader(
                            trailing: ProfileAvatar(
                              uid: account?.uid,
                              name: name,
                              onOpen: () => context.go(AppRoutes.auth),
                            ),
                          ),
                        ),
                        SizedBox(height: 13 * scale),
                        Padding(
                          padding: const EdgeInsets.only(left: 9, right: 5),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Hi, $short',
                                style: type(
                                  39 * scale,
                                  color: context.ink,
                                  tracking: -1.45,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Tooltip(
                            message: ready
                                ? 'Location ready'
                                : 'Get a current position',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(13),
                              onTap: fix.status == FixStatus.locating
                                  ? null
                                  : position,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 44,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.location_on_rounded,
                                        size: 24 * scale,
                                        color: redMark,
                                      ),
                                      SizedBox(width: 7 * scale),
                                      Flexible(
                                        child: Text(
                                          ready ? fix.coordinates : fix.label,
                                          style: type(
                                            20 * scale,
                                            color: context.ink,
                                            tracking: -.45,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 11 * scale),
                        _AlertPanel(height: panelHeight, scale: scale),
                        SizedBox(height: 20 * scale),
                        Row(
                          children: [
                            Expanded(
                              child: _Shortcut(
                                label: 'Contacts',
                                community: false,
                                scale: scale,
                                onTap: () => context.push(AppRoutes.contacts),
                              ),
                            ),
                            SizedBox(width: 13 * scale),
                            Expanded(
                              child: _Shortcut(
                                label: 'Community',
                                community: true,
                                scale: scale,
                                onTap: () =>
                                    openHelpSheet(context, urgent: false),
                              ),
                            ),
                          ],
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

class _AlertPanel extends StatelessWidget {
  const _AlertPanel({required this.height, required this.scale});
  final double height;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final diameter = (height - 78 * scale) / 1.29;
    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(27 * scale),
        side: BorderSide(color: context.edge, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      color: context.dim ? const Color(0xff1d3246) : const Color(0xffeaf3fe),
      child: CustomPaint(
        painter: Contours(context.dim, panel: true),
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 26 * scale, 12, 20 * scale),
          child: Column(
            children: [
              SosButton(
                diameter: diameter,
                onPressed: () => context.push(AppRoutes.request),
              ),
              SizedBox(height: 9 * scale),
              Text(
                'Tap for SOS options',
                textAlign: TextAlign.center,
                style: type(19 * scale, color: context.ink, tracking: -.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.label,
    required this.community,
    required this.scale,
    required this.onTap,
  });
  final String label;
  final bool community;
  final double scale;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20 * scale),
          side: BorderSide(color: context.edge),
        ),
        clipBehavior: Clip.antiAlias,
        color: context.cardFill,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              19 * scale,
              15 * scale,
              13 * scale,
              18 * scale,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 5 * scale),
                      child: CustomPaint(
                        size: Size(47 * scale, 39 * scale),
                        painter: _ShortcutGlyph(
                          community,
                          context.dim ? context.ink : crimson,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.north_east_rounded,
                      size: 22 * scale,
                      color: context.ink,
                    ),
                  ],
                ),
                SizedBox(height: 9 * scale),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: type(
                      21 * scale,
                      color: context.ink,
                      weight: FontWeight.w500,
                      tracking: -.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Thin strokes match the two approved shortcut glyphs.
class _ShortcutGlyph extends CustomPainter {
  const _ShortcutGlyph(this.community, this.color);
  final bool community;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 47, size.height / 39);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    if (community) {
      canvas.drawCircle(const Offset(13, 10), 6.4, pen);
      canvas.drawCircle(const Offset(33, 11), 5.8, pen);
      canvas.drawPath(
        Path()
          ..moveTo(2, 34)
          ..cubicTo(2, 17, 26, 17, 26, 34),
        pen,
      );
      canvas.drawPath(
        Path()
          ..moveTo(26, 23)
          ..cubicTo(34, 18, 45, 23, 45, 32),
        pen,
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(4, 2, 29, 35),
          const Radius.circular(5),
        ),
        pen,
      );
      canvas.drawCircle(const Offset(18.5, 13), 4.3, pen);
      canvas.drawPath(
        Path()
          ..moveTo(10, 29)
          ..cubicTo(10, 18, 27, 18, 27, 29),
        pen,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShortcutGlyph oldDelegate) =>
      oldDelegate.color != color || oldDelegate.community != community;
}
