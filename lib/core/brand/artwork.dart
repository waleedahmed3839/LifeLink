import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'brand.dart';

/// Fine contour lines on opposite corners, or around the SOS panel.
class Contours extends CustomPainter {
  const Contours(this.dark, {this.panel = false, this.compact = false});
  final bool dark;
  final bool panel;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .72
      ..color = (dark ? const Color(0xff5789b1) : const Color(0xff8dbfed))
          .withValues(alpha: dark ? .57 : .78);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (!panel) {
      final k = math.min(1.26, w / 384);
      void corner() {
        for (int i = 0; i < 7; i++) {
          final u = i * 22.0;
          final path = Path()
            ..moveTo(-190 + u, -22)
            ..cubicTo(
              -214 + u,
              96 - u * .31,
              -104 + u * .60,
              30 - u * .25,
              -90 + u * .73,
              112 - u * .5,
            )
            ..cubicTo(
              -74 + u * .68,
              188 - u * .55,
              -14 + u * .52,
              182 - u * .48,
              32,
              202 - u * .5,
            );
          canvas.drawPath(path, pen);
        }
      }

      canvas.save();
      canvas.translate(w, 0);
      canvas.scale(k);
      corner();
      canvas.restore();
      canvas.translate(0, h);
      canvas.rotate(math.pi);
      canvas.scale(compact ? k * .60 : k);
      corner();
    } else {
      canvas.scale(w / 356, h / 300);
      for (var i = 0; i < 6; i++) {
        final a = i * 11.0;
        final left = Path()
          ..moveTo(93 - a, -15)
          ..cubicTo(78 - a, 56, 15 - a, 10, 13 - a, 80)
          ..cubicTo(9 - a, 127, -60 - a, 133, -20, 168)
          ..cubicTo(18 - a, 196, 70 - a, 199, 41 - a, 273)
          ..quadraticBezierTo(30 - a, 300, 37 - a, 321);
        final right = Path()
          ..moveTo(322 + a, -18)
          ..cubicTo(217 + a, 83, 358 + a, 74, 314 + a, 178)
          ..cubicTo(270 + a, 270, 342 + a, 243, 345 + a, 318);
        canvas.drawPath(left, pen);
        canvas.drawPath(right, pen);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(Contours oldDelegate) =>
      dark != oldDelegate.dark ||
      panel != oldDelegate.panel ||
      compact != oldDelegate.compact;
}

/// Decorative illustration only. No map tiles or user location are loaded.
class WelcomeArt extends CustomPainter {
  const WelcomeArt(this.dark);
  final bool dark;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 384, size.height / 272);
    const center = Offset(192, 182);
    final lines = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.6;
    final blue = dark ? const Color(0xff456986) : const Color(0xffbcd8f5);
    lines.shader = RadialGradient(
      colors: [blue, blue.withValues(alpha: .8), blue.withValues(alpha: 0)],
      stops: const [0, .40, 1],
    ).createShader(const Rect.fromLTWH(17, -39, 350, 350));
    final grid = Path()
      ..moveTo(66, 0)
      ..lineTo(11, 77)
      ..lineTo(110, 118)
      ..lineTo(190, 0)
      ..moveTo(30, 7)
      ..lineTo(211, 77)
      ..lineTo(269, -6)
      ..moveTo(3, 64)
      ..lineTo(387, 222)
      ..moveTo(57, 263)
      ..lineTo(182, 89)
      ..lineTo(360, 156)
      ..moveTo(212, 77)
      ..lineTo(274, 100)
      ..lineTo(346, -1)
      ..moveTo(15, 213)
      ..lineTo(156, 273)
      ..lineTo(326, 22)
      ..moveTo(0, 151)
      ..lineTo(100, 193)
      ..lineTo(277, 261)
      ..moveTo(222, 270)
      ..lineTo(380, 39)
      ..moveTo(123, 0)
      ..lineTo(2, 179)
      ..moveTo(108, 117)
      ..quadraticBezierTo(72, 153, 0, 125)
      ..moveTo(221, 8)
      ..lineTo(397, 77)
      ..moveTo(331, 127)
      ..lineTo(388, 148)
      ..moveTo(290, 187)
      ..quadraticBezierTo(350, 200, 396, 167)
      ..moveTo(300, 255)
      ..lineTo(364, 155);
    c.drawPath(grid, lines);
    final ink = dark ? const Color(0xffc0d4e8) : const Color(0xff425573);
    lines
      ..shader = null
      ..color = ink
      ..strokeWidth = 1.8;
    final trail = Path()
      ..moveTo(84, 62)
      ..cubicTo(145, 79, 66, 162, 192, 182)
      ..cubicTo(271, 205, 306, 167, 318, 212);
    for (final m in trail.computeMetrics()) {
      for (double i = 0; i < m.length; i += 9) {
        c.drawPath(m.extractPath(i, i + 3.8), lines);
      }
    }
    for (final point in [const Offset(84, 62), const Offset(318, 212)]) {
      c.drawCircle(point, 4.7, Paint()..color = dark ? midnight : Colors.white);
      c.drawCircle(point, 4.7, lines);
    }
    for (final radius in [30.0, 52.0, 74.0]) {
      final oval = Rect.fromCenter(
        center: center,
        width: radius * 2,
        height: radius * .72,
      );
      c.drawOval(oval, Paint()..color = redMark.withValues(alpha: .045));
      c.drawOval(
        oval,
        lines
          ..color = redMark.withValues(alpha: .68 - radius / 220)
          ..strokeWidth = .75,
      );
    }
    final pin = Path()
      ..moveTo(192, 173)
      ..cubicTo(178, 152, 143, 124, 143, 96)
      ..cubicTo(143, 30, 241, 30, 241, 96)
      ..cubicTo(241, 124, 206, 152, 192, 173)
      ..close();
    c.drawPath(pin, Paint()..color = crimson);
    c.drawOval(
      Rect.fromCenter(center: center, width: 14, height: 8),
      Paint()..color = redMark,
    );
    final heart = Path()
      ..moveTo(192, 119)
      ..lineTo(171, 99)
      ..cubicTo(156, 84, 177, 65, 192, 80)
      ..cubicTo(207, 65, 228, 84, 213, 99)
      ..close();
    c.drawPath(heart, Paint()..color = Colors.white);
    c.restore();
  }

  @override
  bool shouldRepaint(WelcomeArt oldDelegate) => dark != oldDelegate.dark;
}
