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

















































































































































    final coin = TextPainter(text: const TextSpan(text: r'R$', style: TextStyle(color: brown, fontSize: 17, fontWeight: FontWeight.w900)), textDirection: TextDirection.ltr);
