import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';

class EnvironmentNoiseMeter extends StatelessWidget {
  final double? reading;
  final double limit;
  final double progress;
  final String message;
  final bool complete;
  final bool failed, waiting;

  const EnvironmentNoiseMeter({
    super.key,
    required this.reading,
    required this.limit,
    required this.progress,
    required this.message,
    required this.complete,
    this.failed = false,
    this.waiting = false,
  });

  double get _maxScale => limit > 80 ? 120.0 : 80.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final hasReading = reading != null;
    final isLoud = hasReading && reading! > limit;

    final safeColor = clinical.standardMode; // Sky-Azure Blue from logo
    final loudColor = scheme.error;
    final activeColor = failed
        ? loudColor
        : complete
        ? safeColor
        : !hasReading
        ? scheme.outline
        : isLoud
        ? loudColor
        : safeColor;

    final statusLabel = failed
        ? 'MICROPHONE UNAVAILABLE'
        : complete
        ? 'ENVIRONMENT READY'
        : !hasReading
        ? (waiting ? 'WAITING FOR SOUND' : 'INITIALIZING MIC')
        : isLoud
        ? 'TOO LOUD'
        : 'QUIET — HOLD STILL';

    final remainingSeconds = ((1.0 - progress) * 5.0).clamp(0.0, 5.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Status Badge
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: activeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: activeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      statusLabel,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: activeColor,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // 180-Degree Precision Speedometer Dial
            SizedBox(
              width: 280,
              height: 162,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: 0,
                  end: (reading ?? 0).clamp(0.0, _maxScale),
                ),
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                builder: (context, animatedValue, _) {
                  return CustomPaint(
                    painter: _PrecisionGaugePainter(
                      value: hasReading ? animatedValue : null,
                      limit: limit,
                      maxScale: _maxScale,
                      safeStartColor: clinical.fsMode, // Logo Lavender
                      safeEndColor: clinical.standardMode, // Logo Sky Blue
                      loudColor: loudColor,
                      activeColor: activeColor,
                      isLoud: isLoud,
                      needleBodyColor: scheme.onSurface,
                      hubFillColor: scheme.surfaceContainerLowest,
                      tickColor: scheme.outlineVariant,
                      textColor: scheme.onSurfaceVariant,
                    ),
                  );
                },
              ),
            ),

            // Clean Single-Number Readout Pill
            Container(
              constraints: const BoxConstraints(minWidth: 88),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                hasReading ? '${reading!.toStringAsFixed(0)} dB' : '-- dB',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: hasReading ? activeColor : scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // A failed check has no running countdown.
            if (!failed)
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          complete
                              ? 'Quiet check passed'
                              : 'Quiet stability timer',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        complete
                            ? '5.0s / 5.0s'
                            : isLoud || !hasReading
                            ? '5.0s left'
                            : '${remainingSeconds.toStringAsFixed(1)}s left',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: activeColor,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: complete ? 1.0 : progress,
                      minHeight: 7,
                      backgroundColor: scheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(activeColor),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 14),

            // Status Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: isLoud ? loudColor : scheme.onSurface,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrecisionGaugePainter extends CustomPainter {
  final double? value;
  final double limit;
  final double maxScale;
  final Color safeStartColor;
  final Color safeEndColor;
  final Color loudColor;
  final Color activeColor;
  final bool isLoud;
  final Color needleBodyColor;
  final Color hubFillColor;
  final Color tickColor;
  final Color textColor;

  _PrecisionGaugePainter({
    required this.value,
    required this.limit,
    required this.maxScale,
    required this.safeStartColor,
    required this.safeEndColor,
    required this.loudColor,
    required this.activeColor,
    required this.isLoud,
    required this.needleBodyColor,
    required this.hubFillColor,
    required this.tickColor,
    required this.textColor,
  });

  // Clean 180-degree semi-circle (pi -> 2*pi)
  static const double _startAngle = math.pi;
  static const double _sweepAngle = math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 16);
    final radius = math.min(size.width / 2 - 18, size.height - 28);
    const arcWidth = 14.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final limitRatio = (limit / maxScale).clamp(0.0, 1.0);
    final safeSweep = _sweepAngle * limitRatio;
    final loudSweep = _sweepAngle * (1.0 - limitRatio);

    // 1. Subtle Safe (Logo-tinted) & Loud Zone Track
    canvas.drawArc(
      rect,
      _startAngle,
      safeSweep,
      false,
      Paint()
        ..color = safeEndColor.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = arcWidth
        ..strokeCap = StrokeCap.butt,
    );

    canvas.drawArc(
      rect,
      _startAngle + safeSweep,
      loudSweep,
      false,
      Paint()
        ..color = loudColor.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = arcWidth
        ..strokeCap = StrokeCap.butt,
    );

    // 2. Active Illuminated Arc (Lavender -> Sky Blue gradient when safe, Red when loud)
    if (value != null && value! > 0) {
      final valueRatio = (value! / maxScale).clamp(0.0, 1.0);
      final activePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = arcWidth
        ..strokeCap = StrokeCap.butt;

      if (isLoud) {
        activePaint.color = loudColor;
      } else {
        activePaint.shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [safeStartColor, safeEndColor],
        ).createShader(rect);
      }

      canvas.drawArc(
        rect,
        _startAngle,
        _sweepAngle * valueRatio,
        false,
        activePaint,
      );
    }

    // 3. Fine Radial Tick Marks + Numeric Scale Labels (0, 20, 40, 60, 80)
    const totalTicks = 40; // Every 2 units
    for (int i = 0; i <= totalTicks; i++) {
      final ratio = i / totalTicks;
      final angle = _startAngle + _sweepAngle * ratio;
      final isMajor = i % 10 == 0; // 0, 20, 40, 60, 80
      final isMedium = i % 5 == 0; // 10, 30, 50, 70

      final outerR = radius - arcWidth / 2 - 5;
      final innerR =
          outerR -
          (isMajor
              ? 10
              : isMedium
              ? 6
              : 3.5);

      canvas.drawLine(
        Offset(
          center.dx + outerR * math.cos(angle),
          center.dy + outerR * math.sin(angle),
        ),
        Offset(
          center.dx + innerR * math.cos(angle),
          center.dy + innerR * math.sin(angle),
        ),
        Paint()
          ..color = isMajor ? textColor.withValues(alpha: 0.8) : tickColor
          ..strokeWidth = isMajor ? 1.8 : 1.0
          ..strokeCap = StrokeCap.round,
      );

      if (isMajor) {
        final labelValue = ((maxScale / totalTicks) * i).round().toString();
        final labelRadius = innerR - 13;
        final textPainter = TextPainter(
          text: TextSpan(
            text: labelValue,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final labelPos = Offset(
          center.dx + labelRadius * math.cos(angle) - textPainter.width / 2,
          center.dy + labelRadius * math.sin(angle) - textPainter.height / 2,
        );
        textPainter.paint(canvas, labelPos);
      }
    }

    // 4. Threshold Limit Marker Tick on Outer Rim
    final limitAngle = _startAngle + safeSweep;
    final limitInner = radius - arcWidth / 2 - 2;
    final limitOuter = radius + arcWidth / 2 + 5;
    canvas.drawLine(
      Offset(
        center.dx + limitInner * math.cos(limitAngle),
        center.dy + limitInner * math.sin(limitAngle),
      ),
      Offset(
        center.dx + limitOuter * math.cos(limitAngle),
        center.dy + limitOuter * math.sin(limitAngle),
      ),
      Paint()
        ..color = loudColor
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );

    // 5. Tapered Instrument Needle
    final currentRatio = ((value ?? 0) / maxScale).clamp(0.0, 1.0);
    final needleAngle = _startAngle + _sweepAngle * currentRatio;
    final needleTipLength = radius - arcWidth / 2 - 4;
    const tailLength = 12.0;
    const baseHalfWidth = 4.2;

    final cosA = math.cos(needleAngle);
    final sinA = math.sin(needleAngle);
    final perpCos = math.cos(needleAngle + math.pi / 2);
    final perpSin = math.sin(needleAngle + math.pi / 2);

    final tip = Offset(
      center.dx + needleTipLength * cosA,
      center.dy + needleTipLength * sinA,
    );
    final tail = Offset(
      center.dx - tailLength * cosA,
      center.dy - tailLength * sinA,
    );
    final leftBase = Offset(
      center.dx + baseHalfWidth * perpCos,
      center.dy + baseHalfWidth * perpSin,
    );
    final rightBase = Offset(
      center.dx - baseHalfWidth * perpCos,
      center.dy - baseHalfWidth * perpSin,
    );

    final needlePath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(leftBase.dx, leftBase.dy)
      ..lineTo(tail.dx, tail.dy)
      ..lineTo(rightBase.dx, rightBase.dy)
      ..close();

    canvas.drawShadow(
      needlePath,
      Colors.black.withValues(alpha: 0.35),
      3.0,
      false,
    );

    canvas.drawPath(
      needlePath,
      Paint()
        ..color = value == null ? tickColor : needleBodyColor
        ..style = PaintingStyle.fill,
    );

    // 6. Layered Center Hub Cap
    canvas.drawCircle(
      center,
      11,
      Paint()..color = value == null ? tickColor : needleBodyColor,
    );
    canvas.drawCircle(center, 6.5, Paint()..color = hubFillColor);
    canvas.drawCircle(
      center,
      3.5,
      Paint()..color = value == null ? tickColor : activeColor,
    );
  }

  @override
  bool shouldRepaint(covariant _PrecisionGaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.limit != limit ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.isLoud != isLoud;
  }
}
