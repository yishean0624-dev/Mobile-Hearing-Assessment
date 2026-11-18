import 'package:flutter/material.dart';

class AudiogramPainter extends CustomPainter {
  final Map<String, dynamic> l;
  final Map<String, dynamic> r;
  final Map<String, dynamic> nbL;
  final Map<String, dynamic> nbR;

  AudiogramPainter(this.l, this.r, [this.nbL = const {}, this.nbR = const {}]);

  @override
  void paint(Canvas c, Size s) {
    final pGrid = Paint()
      ..color = Colors.grey.shade300
      ..style = PaintingStyle.stroke;

    final pL = Paint()
      ..color = Colors.indigo
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final pR = Paint()
      ..color = Colors.red
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final pNbL = Paint()
      ..color = Colors.indigo.withOpacity(0.3)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final pNbR = Paint()
      ..color = Colors.red.withOpacity(0.3)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    List<String> x = [
      "250",
      "500",
      "1000",
      "1500",
      "2000",
      "3000",
      "4000",
      "6000",
      "8000",
    ];

    for (int i = 0; i < x.length; i++) {
      double dx = (s.width / (x.length - 1)) * i;
      c.drawLine(Offset(dx, 0), Offset(dx, s.height), pGrid);
      TextPainter tp = TextPainter(
        text: TextSpan(
          text: x[i],
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(c, Offset(dx - (tp.width / 2), s.height + 8));
    }

    for (int i = 0; i <= 5; i++) {
      double dy = (s.height / 5) * i;
      c.drawLine(Offset(0, dy), Offset(s.width, dy), pGrid);
      int dbVal = i * 20;
      TextPainter tp = TextPainter(
        text: TextSpan(
          text: "$dbVal",
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(c, Offset(-22, dy - (tp.height / 2)));
    }

    void dLine(Map<String, dynamic> d, Paint p, bool left, bool isNarrowband) {
      List<Offset> pts = [];
      for (int i = 0; i < x.length; i++) {
        if (d.containsKey(x[i])) {
          double v = d[x[i]]!;
          if (v > 1) v = 1;
          Offset pt = Offset((s.width / (x.length - 1)) * i, v * s.height);
          pts.add(pt);

          if (left) {
            c.drawLine(pt - const Offset(4, 4), pt + const Offset(4, 4), p);
            c.drawLine(pt + const Offset(4, -4), pt - const Offset(4, -4), p);
          } else {
            c.drawCircle(pt, 4, p);
          }
        }
      }
      for (int i = 0; i < pts.length - 1; i++) {
        c.drawLine(pts[i], pts[i + 1], p);
      }
    }

    if (nbL.isNotEmpty) dLine(nbL, pNbL, true, true);
    if (nbR.isNotEmpty) dLine(nbR, pNbR, false, true);

    dLine(l, pL, true, false);
    dLine(r, pR, false, false);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
