import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../safety/common.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/brand/brand.dart';

class ProfilePanel extends StatelessWidget {
  const ProfilePanel({required this.child, this.color, super.key});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: context.edge),
    ),
    clipBehavior: Clip.antiAlias,
    color: color ?? context.cardFill,
    child: child,
  );
}

enum _Item {
  medical('Medical ID', Icons.medical_information_outlined, AppRoutes.medical),
  qr('Emergency QR', Icons.qr_code_rounded, AppRoutes.qr),
  safety('Personal safety', Icons.shield_outlined, AppRoutes.safety),
  contacts('Emergency contacts', Icons.contacts_outlined, AppRoutes.contacts),
  privacy('Privacy & security', Icons.fingerprint_rounded, AppRoutes.privacy),
  notifications(
    'Notifications',
    Icons.notifications_none_rounded,
    AppRoutes.notifications,
  ),
  language('Language', Icons.language_rounded, AppRoutes.language);

  const _Item(this.label, this.icon, this.route);
  final String label, route;
  final IconData icon;
  void open(BuildContext context) => context.push(route);
}

class ProfileShortcuts extends StatelessWidget {
  const ProfileShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.dim ? context.ink : crimson;
    return Row(
      children: [
        for (final item in [_Item.medical, _Item.qr]) ...[
          if (item == _Item.qr) const SizedBox(width: 14),
          Expanded(
            child: ProfilePanel(
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: () => item.open(context),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(17, 12, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            item == _Item.medical
                                ? CustomPaint(
                                    size: const Size.square(36),
                                    painter: _MedicalCross(color),
                                  )
                                : Icon(item.icon, color: color, size: 36),
                            Icon(
                              Icons.north_east_rounded,
                              color: context.ink,
                              size: 21,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.label,
                            maxLines: 1,
                            style: type(
                              18,
                              weight: FontWeight.w500,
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
        ],
      ],
    );
  }
}

class _MedicalCross extends CustomPainter {
  const _MedicalCross(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.65;
    canvas.drawPath(
      Path()
        ..moveTo(13, 3)
        ..lineTo(23, 3)
        ..lineTo(23, 13)
        ..lineTo(33, 13)
        ..lineTo(33, 23)
        ..lineTo(23, 23)
        ..lineTo(23, 33)
        ..lineTo(13, 33)
        ..lineTo(13, 23)
        ..lineTo(3, 23)
        ..lineTo(3, 13)
        ..lineTo(13, 13)
        ..close(),
      pen,
    );
  }

  @override
  bool shouldRepaint(_MedicalCross old) => old.color != color;
}

class ProfileOptions extends ConsumerWidget {
  const ProfileOptions({required this.rowHeight, super.key});
  final double rowHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const items = [
      _Item.safety,
      _Item.contacts,
      _Item.privacy,
      _Item.notifications,
      _Item.language,
    ];
    return ProfilePanel(
      child: Column(
        children: [
          for (final item in items) ...[
            if (item != items.first)
              Divider(
                height: 0,
                thickness: .75,
                indent: 15,
                endIndent: 15,
                color: context.edge.withValues(alpha: .72),
              ),
            Semantics(
              button: true,
              child: InkWell(
                onTap: () => item.open(context),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: rowHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 14, 8),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 26, color: context.ink),
                        const SizedBox(width: 19),
                        Expanded(
                          child: Text(
                            item.label,
                            style: type(
                              16.5,
                              weight: FontWeight.w500,
                              color: context.ink,
                              tracking: -.3,
                            ),
                          ),
                        ),
                        if (item == _Item.language) ...[
                          const SizedBox(width: 5),
                          Text(
                            ref.watch(messageLanguageProvider).label,
                            style: type(15, color: context.secondaryInk),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 24,
                          color: context.ink,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
