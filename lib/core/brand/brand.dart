import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/theme_controller.dart';

const crimson = Color(0xffdf0022);
const midnight = Color(0xff132638);
const redMark = Color(0xffed0026);

TextStyle type(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w400,
  double tracking = 0,
  double height = 1.23,
}) => TextStyle(
  fontFamily: 'DMSans',
  fontSize: size,
  color: color,
  fontWeight: weight,
  letterSpacing: tracking,
  height: height,
);

extension BrandColors on BuildContext {
  bool get dim => Theme.of(this).brightness == Brightness.dark;
  Color get ink => dim ? const Color(0xfff8fafd) : const Color(0xff0d1d36);
  Color get secondaryInk =>
      dim ? const Color(0xffbfd5ec) : const Color(0xff415574);
  Color get linkColor =>
      dim ? const Color(0xffff747e) : const Color(0xffc90023);
  Color get edge => dim ? const Color(0xff7799b6) : const Color(0xffa0c6e8);
  Color get cardFill => dim ? const Color(0xff22374a) : const Color(0xfff7fbff);
}

/// Logo 01. The two linked strokes are paths, so the mark stays sharp at
/// header size, in the launch animation, and in the Android launcher assets.
class LinkedHeart extends StatelessWidget {
  const LinkedHeart({super.key, required this.width, this.color = redMark});
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: width * 232 / 284,
    child: CustomPaint(painter: HeartMark(color)),
  );
}

class HeartMark extends CustomPainter {
  const HeartMark(this.color);
  final Color color;
  static Path get outline => Path()
    ..moveTo(137, 26)
    ..cubicTo(60, -52, -52, 57, 26, 136)
    ..lineTo(102, 213)
    ..quadraticBezierTo(104, 215, 106, 213)
    ..lineTo(181, 137)
    ..cubicTo(198, 119, 196, 97, 177, 82)
    ..lineTo(104, 155)
    ..lineTo(56, 107)
    ..cubicTo(18, 67, 70, 17, 109, 54)
    ..close()
    ..moveTo(101, 133)
    ..cubicTo(81, 122, 82, 97, 102, 77)
    ..lineTo(154, 24)
    ..cubicTo(232, -50, 337, 58, 259, 136)
    ..lineTo(166, 229)
    ..quadraticBezierTo(159, 236, 152, 229)
    ..lineTo(130, 206)
    ..lineTo(229, 107)
    ..cubicTo(269, 65, 217, 18, 179, 53)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 284, size.height / 232);
    canvas.drawPath(outline, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(HeartMark oldDelegate) => color != oldDelegate.color;
}

class ThemeSwitch extends ConsumerWidget {
  const ThemeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = context.dim;
    return IconButton.outlined(
      tooltip: dark ? 'Use light mode' : 'Use dark mode',
      onPressed: () async {
        final saved = await ref
            .read(themeModeProvider.notifier)
            .toggle(Theme.of(context).brightness);
        if (!saved && context.mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(
              content: Text(
                'Theme changed for this session. Could not save it.',
              ),
            ),
          );
        }
      },
      style: IconButton.styleFrom(
        foregroundColor: context.ink,
        backgroundColor: dark
            ? const Color(0xff2c4356)
            : const Color(0xfff1f8ff),
        side: BorderSide(color: context.edge.withValues(alpha: .75)),
        fixedSize: const Size.square(44),
        padding: EdgeInsets.zero,
      ),
      icon: Icon(
        dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        size: 24,
      ),
    );
  }
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.trailing});
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  const LinkedHeart(width: 39),
                  const SizedBox(width: 9),
                  Text(
                    'LifeLink',
                    style: type(
                      26,
                      color: context.ink,
                      weight: FontWeight.w600,
                      tracking: -1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        const ThemeSwitch(),
        if (trailing != null) ...[const SizedBox(width: 9), trailing!],
      ],
    );
  }
}
