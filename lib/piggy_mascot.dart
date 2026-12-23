import 'dart:math' as math;
import 'package:flutter/material.dart';

class PiggyMascot extends StatelessWidget {
  final Size size;
  final double progress;
  const PiggyMascot({super.key, required this.size, this.progress = 1});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size.width, height: size.height,
    child: CustomPaint(painter: _PiggyPainter(progress)),
  );
}

class _PiggyPainter extends CustomPainter {
  final double progress;
  const _PiggyPainter(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 240, size.height / 240);
    final p = Paint()..isAntiAlias = true;
    void oval(double x, double y, double w, double h, Color color) {
      p.color = color;
      canvas.drawOval(Rect.fromLTWH(x,y,w,h),p);
    }
    void line(double x, double y, double a, double b, Color color, double width) {
      p..color=color..strokeWidth=width..strokeCap=StrokeCap.round;
      canvas.drawLine(Offset(x,y),Offset(a,b),p);
    }
    const gold = Color(0xffe9ad38);
    const dark = Color(0xff71451f);
    const cream = Color(0xffffe4ad);
    const pink = Color(0xffffc7ba);
    final t = progress.clamp(0.0, 1.0).toDouble();
    final lift = 10 * math.sin(t * math.pi * 2).abs();
    oval(48,216,144,12,const Color(0x44705a83));
    oval(66,186,38,30,gold);
    oval(136,186,38,30,gold);
    oval(55,102,130,104,gold);
    oval(63,107,114,90,cream);
    oval(64,65,34,44,gold);
    oval(142,65,34,44,gold);
    oval(71,73,20,27,pink);
    oval(149,73,20,27,pink);
    oval(62,80,116,94,gold);
    oval(68,84,104,83,cream);
    oval(83,105,12,16,dark);
    oval(145,105,12,16,dark);
    oval(85,106,4,5,Colors.white);
    oval(147,106,4,5,Colors.white);
    oval(96,125,48,28,gold);
    oval(100,127,40,22,pink);
    oval(108,134,6,6,dark);
    oval(126,134,6,6,dark);
    line(70,143,49,88-lift,gold,15);
    line(170,143,191,88-lift,gold,15);
    line(35,79-lift,205,79-lift,dark,8);
    line(35,77-lift,205,77-lift,gold,4);
    for (final x in [25.0, 183.0]) {
      oval(x,38-lift,32,37,gold);
      oval(x+4,41-lift,24,29,cream);
      line(x+9,37-lift,x+23,37-lift,dark,4);
      final t = TextPainter(text: const TextSpan(text: r'$', style: TextStyle(color: Color(0xff71451f), fontSize: 18, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout();
      t.paint(canvas,Offset(x+11,45-lift));
    }
    oval(42,77-lift,17,16,cream);
    oval(181,77-lift,17,16,cream);
    // Pequenos brilhos aparecem quando o mascote termina o movimento.
    if (t > 0.55 && t < 1.0) {
      final glow = math.sin(((t - 0.55) / 0.45) * math.pi);
      for (final point in [const Offset(22, 98), const Offset(215, 99), const Offset(120, 24)]) {
        final radius = 6.0 * glow;
        line(point.dx - radius, point.dy, point.dx + radius, point.dy, gold, 2);
        line(point.dx, point.dy - radius, point.dx, point.dy + radius, gold, 2);
      }
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _PiggyPainter oldDelegate) => oldDelegate.progress != progress;
}
