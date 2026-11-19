import 'dart:math';

import 'package:flutter/material.dart';

class GaugePainter extends CustomPainter {
  final int score;
  final bool small;
  GaugePainter(this.score, {required this.small});

  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width / 2, s.height * 0.8);
    final r = s.width * 0.45;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i <= 18; i++) {
      double t = i / 18;
      double a = pi + (pi * t);
      double dx = center.dx + r * cos(a);
      double dy = center.dy + r * sin(a);
      paint.color = (t <= score / 100) ? Colors.blue : Colors.grey.shade300;
      c.drawCircle(Offset(dx, dy), small ? 3 : 6, paint);
    }

    if (!small) {
      double a = pi + (pi * (score / 100));
      c.drawLine(
        center,
        Offset(center.dx + (r - 20) * cos(a), center.dy + (r - 20) * sin(a)),
        Paint()
          ..color = Colors.grey.shade700
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
      c.drawCircle(
        center,
        8,
        Paint()
          ..color = Colors.blue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
