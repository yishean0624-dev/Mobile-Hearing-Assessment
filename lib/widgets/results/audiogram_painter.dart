import 'package:flutter/material.dart';

class AudiogramPainter extends CustomPainter {
  static const List<String> frequencies = [
    '250',
    '500',
    '1000',
    '1500',
    '2000',
    '3000',
    '4000',
    '6000',
    '8000',
  ];

  final Map<String, dynamic> l;
  final Map<String, dynamic> r;
  final Map<String, dynamic> nbL;
  final Map<String, dynamic> nbR;
  final Color? gridColor;
  final Color? labelColor;
  final Color? leftColor;
  final Color? rightColor;
  final Color? surfaceColor;
  final String? selectedFrequency;
  final Color? highlightColor;

  AudiogramPainter(
    this.l,
    this.r, [
    this.nbL = const {},
    this.nbR = const {},
    this.gridColor,
    this.labelColor,
    this.leftColor,
    this.rightColor,
    this.surfaceColor,
    this.selectedFrequency,
    this.highlightColor,
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    final resolvedGrid = gridColor ?? const Color(0xFFD3DCF0);
    final resolvedLabel = labelColor ?? const Color(0xFF5D6B82);
    final resolvedLeft = leftColor ?? const Color(0xFF2B6CB0);
    final resolvedRight = rightColor ?? const Color(0xFFD64545);
    final resolvedSurface = surfaceColor ?? Colors.white;
    final resolvedHighlight = highlightColor ?? resolvedLeft;

    final pGrid = Paint()
      ..color = resolvedGrid
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final pBorder = Paint()
      ..color = resolvedGrid.withValues(alpha: 0.95)
      ..strokeWidth = 1.25
      ..style = PaintingStyle.stroke;

    final pL = Paint()
      ..color = resolvedLeft
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final pR = Paint()
      ..color = resolvedRight
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final pNbL = Paint()
      ..color = resolvedLeft.withValues(alpha: 0.32)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final pNbR = Paint()
      ..color = resolvedRight.withValues(alpha: 0.32)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final pFillSurface = Paint()
      ..color = resolvedSurface
      ..style = PaintingStyle.fill;

    // Subtle normal-range reference band (0-25 relative)
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.25),
      Paint()..color = resolvedLeft.withValues(alpha: 0.045),
    );

    // Vertical frequency grid lines and labels
    for (int i = 0; i < frequencies.length; i++) {
      final freqKey = frequencies[i];
      final dx = (size.width / (frequencies.length - 1)) * i;
      final isSelected = selectedFrequency == freqKey;

      if (isSelected) {
        canvas.drawLine(
          Offset(dx, 0),
          Offset(dx, size.height),
          Paint()
            ..color = resolvedHighlight.withValues(alpha: 0.14)
            ..strokeWidth = 14
            ..style = PaintingStyle.stroke,
        );
        canvas.drawLine(
          Offset(dx, 0),
          Offset(dx, size.height),
          Paint()
            ..color = resolvedHighlight.withValues(alpha: 0.75)
            ..strokeWidth = 1.8
            ..style = PaintingStyle.stroke,
        );
      } else {
        canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), pGrid);
      }

      final label = freqKey.length >= 4 && freqKey.endsWith('000')
          ? '${freqKey[0]}k'
          : freqKey == '1500'
          ? '1.5k'
          : freqKey;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: isSelected ? resolvedHighlight : resolvedLabel,
            fontSize: isSelected ? 11 : 10,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(dx - (tp.width / 2), size.height + 8));
    }

    // Horizontal relative level grid lines and labels
    for (int i = 0; i <= 5; i++) {
      final dy = (size.height / 5) * i;
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), pGrid);
      final relVal = i * 20;
      final tp = TextPainter(
        text: TextSpan(
          text: '$relVal',
          style: TextStyle(
            color: resolvedLabel,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width - 8, dy - (tp.height / 2)));
    }

    canvas.drawRect(Offset.zero & size, pBorder);

    void drawSeries(
      Map<String, dynamic> data,
      Paint paint,
      bool isLeft,
      bool highlightable,
    ) {
      final pts = <(String, Offset)>[];
      for (int i = 0; i < frequencies.length; i++) {
        final key = frequencies[i];
        final raw = data[key];
        if (raw is num) {
          final v = raw.toDouble().clamp(0.0, 1.0);
          pts.add((
            key,
            Offset((size.width / (frequencies.length - 1)) * i, v * size.height),
          ));
        }
      }

      for (int i = 0; i < pts.length - 1; i++) {
        canvas.drawLine(pts[i].$2, pts[i + 1].$2, paint);
      }

      for (final (key, pt) in pts) {
        final isSelected = highlightable && selectedFrequency == key;
        if (isSelected) {
          canvas.drawCircle(
            pt,
            10,
            Paint()..color = paint.color.withValues(alpha: 0.18),
          );
        }
        final rMark = isSelected ? 5.5 : 4.5;
        if (isLeft) {
          canvas.drawLine(
            pt - Offset(rMark, rMark),
            pt + Offset(rMark, rMark),
            paint,
          );
          canvas.drawLine(
            pt + Offset(rMark, -rMark),
            pt - Offset(rMark, -rMark),
            paint,
          );
        } else {
          canvas.drawCircle(pt, rMark, pFillSurface);
          canvas.drawCircle(pt, rMark, paint);
        }
      }
    }

    if (nbL.isNotEmpty) drawSeries(nbL, pNbL, true, false);
    if (nbR.isNotEmpty) drawSeries(nbR, pNbR, false, false);

    drawSeries(l, pL, true, true);
    drawSeries(r, pR, false, true);
  }

  @override
  bool shouldRepaint(covariant AudiogramPainter oldDelegate) =>
      oldDelegate.selectedFrequency != selectedFrequency ||
      oldDelegate.l != l ||
      oldDelegate.r != r ||
      oldDelegate.nbL != nbL ||
      oldDelegate.nbR != nbR ||
      oldDelegate.gridColor != gridColor;
}
