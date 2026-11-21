import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Circular radial progress ring for 0–100 assessment scores
/// (visually distinct from the 180-degree dB room-noise speedometer).
class GaugePainter extends CustomPainter {
  final int score;
  final bool small;
  final Color? activeColor;
  final Color? trackColor;
  final List<Color>? gradientColors;
  final Color? thumbSurfaceColor;

  GaugePainter(
    this.score, {
    required this.small,
    this.activeColor,
    this.trackColor,
    this.gradientColors,
    this.thumbSurfaceColor,
  });

  static const double _startAngle = -math.pi / 2;
  static const double _fullCircle = math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = score.clamp(0, 100);
    final progress = clamped / 100.0;
    final strokeWidth = small ? 7.0 : 13.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final resolvedTrack = trackColor ?? const Color(0xFFD6DFF0);
    final resolvedActive = activeColor ?? const Color(0xFF2B82E0);

    // Background ring track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = resolvedTrack.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress > 0) {
      final sweep = _fullCircle * progress;
      final colors = gradientColors ?? [const Color(0xFF8856EB), resolvedActive];
      final arcPaint = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: _fullCircle,
          colors: [...colors, colors.first],
          transform: const GradientRotation(_startAngle),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, _startAngle, sweep, false, arcPaint);

      if (!small && progress < 1.0) {
        final endAngle = _startAngle + sweep;
        final endPoint = Offset(
          center.dx + radius * math.cos(endAngle),
          center.dy + radius * math.sin(endAngle),
        );
        canvas.drawCircle(
          endPoint,
          strokeWidth * 0.36,
          Paint()..color = thumbSurfaceColor ?? Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant GaugePainter oldDelegate) =>
      oldDelegate.score != score ||
      oldDelegate.small != small ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.thumbSurfaceColor != thumbSurfaceColor;
}
