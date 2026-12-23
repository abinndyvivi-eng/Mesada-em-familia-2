import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Mascote vetorial desenhado em Flutter: porquinho simpático levantando
/// uma barra com dois saquinhos de dinheiro. Não depende de arquivos de imagem.
class PiggyMascot extends StatelessWidget {
  final Size size;
  final double progress;
  const PiggyMascot({super.key, required this.size, this.progress = 1});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size.width,
    height: size.height,
    child: CustomPaint(
      painter: _PiggyPainter(progress.clamp(0.0, 1.0)),
      size: size,
    ),
  );
}

class _PiggyPainter extends CustomPainter {
  final double progress;
  _PiggyPainter(this.progress);

  static const outline = Color(0xFF76564B);
  static const skin = Color(0xFFF4B9A7);
  static const skinLight = Color(0xFFFFD8C9);
  static const gold = Color(0xFFC49A45);
  static const goldLight = Color(0xFFFFE4A0);
  static const brown = Color(0xFF79543A);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 300;
    final sy = size.height / 250;
    canvas.save();
    canvas.scale(sx, sy);

    final stroke = Paint()..color = outline..style = PaintingStyle.stroke
      ..strokeWidth = 4.2..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final fill = Paint()..style = PaintingStyle.fill;
    final softShadow = Paint()..color = const Color(0x1C6A4A37);

    // sombra delicada no chão
    canvas.drawOval(Rect.fromCenter(center: const Offset(150, 231), width: 166, height: 13), softShadow);

    // orelhas
    fill.color = skin;
    final leftEar = Path()..moveTo(91, 72)..quadraticBezierTo(66, 22, 48, 43)
      ..quadraticBezierTo(39, 62, 83, 100)..close();
    canvas.drawPath(leftEar, fill); canvas.drawPath(leftEar, stroke);
    fill.color = const Color(0xFFE99B91);
    canvas.drawPath(Path()..moveTo(78, 75)..quadraticBezierTo(59, 48, 57, 53)
      ..quadraticBezierTo(57, 69, 79, 87)..close(), fill);

    final rightEar = Path()..moveTo(204, 75)..quadraticBezierTo(235, 25, 251, 49)
      ..quadraticBezierTo(260, 70, 216, 103)..close();
    fill.color = skin; canvas.drawPath(rightEar, fill); canvas.drawPath(rightEar, stroke);
    fill.color = const Color(0xFFE99B91);
    canvas.drawPath(Path()..moveTo(220, 78)..quadraticBezierTo(242, 49, 245, 57)
      ..quadraticBezierTo(244, 72, 218, 90)..close(), fill);

    // corpo arredondado
    fill.color = skin;
    canvas.drawOval(const Rect.fromLTWH(72, 78, 156, 139), fill);
    canvas.drawOval(const Rect.fromLTWH(72, 78, 156, 139), stroke);
    fill.color = skinLight;
    canvas.drawOval(const Rect.fromLTWH(91, 91, 54, 25), fill);

    // pernas e pezinhos
    fill.color = skin;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(104, 194, 34, 34), const Radius.circular(13)), fill);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(163, 194, 34, 34), const Radius.circular(13)), fill);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(104, 194, 34, 34), const Radius.circular(13)), stroke);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(163, 194, 34, 34), const Radius.circular(13)), stroke);
    fill.color = const Color(0xFFFFE9DF);
    canvas.drawLine(const Offset(116, 217), const Offset(126, 217), stroke..color = outline..strokeWidth = 2.5);
    canvas.drawLine(const Offset(175, 217), const Offset(185, 217), stroke);

    // braços levantando a barra; a rotação sobe durante a abertura
    final raise = Curves.easeOutBack.transform(((progress - .28) / .48).clamp(0.0, 1.0));
    final armY = 125 - raise * 49;
    final armPaint = Paint()..color = skin..style = PaintingStyle.stroke
      ..strokeWidth = 18..strokeCap = StrokeCap.round;
    final armOutline = Paint()..color = outline..style = PaintingStyle.stroke
      ..strokeWidth = 22..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(84, 130), Offset(60, armY + 4), armOutline);
    canvas.drawLine(Offset(84, 130), Offset(60, armY + 4), armPaint);
    canvas.drawLine(Offset(216, 130), Offset(240, armY + 4), armOutline);
    canvas.drawLine(Offset(216, 130), Offset(240, armY + 4), armPaint);

    // barra e dois saquinhos dourados
    canvas.save();
    canvas.translate(150, 0);
    canvas.rotate((1 - raise) * -.035);
    canvas.translate(-150, 0);
    final barY = 48 - raise * 13;
    final bar = Paint()..color = gold..strokeWidth = 8..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(53, barY), Offset(247, barY), bar);
    canvas.drawCircle(Offset(53, barY), 6, Paint()..color = goldLight);
    canvas.drawCircle(Offset(247, barY), 6, Paint()..color = goldLight);
    _drawMoneyBag(canvas, const Offset(48, 17 + 0), 0.78);
    _drawMoneyBag(canvas, const Offset(252, 17 + 0), 0.78);
    canvas.restore();

    // mãos por cima da barra
    fill.color = skin;
    canvas.drawCircle(Offset(60, armY + 2), 10, fill);
    canvas.drawCircle(Offset(240, armY + 2), 10, fill);
    canvas.drawCircle(Offset(60, armY + 2), 10, stroke);
    canvas.drawCircle(Offset(240, armY + 2), 10, stroke);

    // focinho
    fill.color = const Color(0xFFE98F8A);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(119, 132, 62, 43), const Radius.circular(20)), fill);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(119, 132, 62, 43), const Radius.circular(20)), stroke);
    final nostril = Paint()..color = const Color(0xFF9C5F5C);
    canvas.drawOval(const Rect.fromLTWH(135, 147, 7, 13), nostril);
    canvas.drawOval(const Rect.fromLTWH(158, 147, 7, 13), nostril);

    // olhos piscam rapidamente no final da animação
    final blink = progress > .82 && progress < .9;
    final eyePaint = Paint()..color = outline..strokeWidth = 3.5..strokeCap = StrokeCap.round;
    if (blink) {
      canvas.drawLine(const Offset(111, 119), const Offset(126, 119), eyePaint);
      canvas.drawLine(const Offset(174, 119), const Offset(189, 119), eyePaint);
    } else {
      canvas.drawOval(const Rect.fromLTWH(114, 111, 9, 14), Paint()..color = outline);
      canvas.drawOval(const Rect.fromLTWH(177, 111, 9, 14), Paint()..color = outline);
      canvas.drawCircle(const Offset(117, 115), 2.5, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(180, 115), 2.5, Paint()..color = Colors.white);
    }

    // bochechas e sorriso
    final blush = Paint()..color = const Color(0x55E77D78);
    canvas.drawOval(const Rect.fromLTWH(91, 137, 22, 12), blush);
    canvas.drawOval(const Rect.fromLTWH(187, 137, 22, 12), blush);
    final smile = Paint()..color = outline..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round;
    canvas.drawArc(const Rect.fromLTWH(132, 163, 36, 20), .15, math.pi - .3, false, smile);

    // estrelinhas discretas
    final sparkle = Paint()..color = goldLight..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    _star(canvas, const Offset(25, 103), 8, sparkle);
    _star(canvas, const Offset(276, 111), 7, sparkle);
    if (progress > .72) {
      _star(canvas, const Offset(28, 31), 6, sparkle);
      _star(canvas, const Offset(273, 35), 6, sparkle);
    }
    canvas.restore();
  }

  void _drawMoneyBag(Canvas canvas, Offset center, double scale) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    final bag = Path()..moveTo(-23, 15)..quadraticBezierTo(-31, -3, -17, -16)
      ..quadraticBezierTo(-8, -24, -11, -34)..quadraticBezierTo(0, -28, 11, -34)
      ..quadraticBezierTo(8, -23, 18, -16)..quadraticBezierTo(31, -2, 23, 15)
      ..quadraticBezierTo(13, 30, 0, 28)..quadraticBezierTo(-15, 28, -23, 15)..close();
    final p = Paint()..color = goldLight;
    canvas.drawPath(bag, p);
    canvas.drawPath(bag, Paint()..color = brown..style = PaintingStyle.stroke..strokeWidth = 3.5..strokeJoin = StrokeJoin.round);
    final tie = Paint()..color = gold..strokeWidth = 4..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-10, -23), const Offset(10, -23), tie);
    final coin = TextPainter(text: const TextSpan(text: r'R, style: TextStyle(color: brown, fontSize: 17, fontWeight: FontWeight.w900)), textDirection: TextDirection.ltr);
    coin.layout(); coin.paint(canvas, Offset(-coin.width / 2, -5));
    canvas.restore();
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    canvas.drawLine(Offset(c.dx, c.dy-r), Offset(c.dx, c.dy+r), p);
    canvas.drawLine(Offset(c.dx-r, c.dy), Offset(c.dx+r, c.dy), p);
    canvas.drawLine(Offset(c.dx-r*.65, c.dy-r*.65), Offset(c.dx+r*.65, c.dy+r*.65), p);
    canvas.drawLine(Offset(c.dx-r*.65, c.dy+r*.65), Offset(c.dx+r*.65, c.dy-r*.65), p);
  }

  @override
  bool shouldRepaint(covariant _PiggyPainter oldDelegate) => oldDelegate.progress != progress;
}
, style: TextStyle(color: brown, fontSize: 17, fontWeight: FontWeight.w900)), textDirection: TextDirection.ltr);
    coin.layout(); coin.paint(canvas, Offset(-coin.width / 2, -5));
    canvas.restore();
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    canvas.drawLine(Offset(c.dx, c.dy-r), Offset(c.dx, c.dy+r), p);
    canvas.drawLine(Offset(c.dx-r, c.dy), Offset(c.dx+r, c.dy), p);
    canvas.drawLine(Offset(c.dx-r*.65, c.dy-r*.65), Offset(c.dx+r*.65, c.dy+r*.65), p);
    canvas.drawLine(Offset(c.dx-r*.65, c.dy+r*.65), Offset(c.dx+r*.65, c.dy-r*.65), p);
  }

  @override
  bool shouldRepaint(covariant _PiggyPainter oldDelegate) => oldDelegate.progress != progress;
}
