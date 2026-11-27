import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'theme.dart';

/// La marque de l'agent IA : une pastille unie, cernée de deux arcs qui tournent.
class AgentOrb extends StatelessWidget {
  const AgentOrb({super.key, this.size = 56, this.icon = true, this.color = AzColors.ink});

  final double size;
  final bool icon;
  final Color color;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox.square(
      dimension: size,
      child: Looping(
        period: const Duration(seconds: 4),
        builder: (context, t) => CustomPaint(
          painter: _OrbPainter(t, color),
          child: icon
              ? Center(
                  child: Icon(Icons.auto_awesome_rounded, color: Colors.white, size: size * 0.42),
                )
              : null,
        ),
      ),
    ),
  );
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.t, this.color) : super(repaint: t);

  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final stroke = math.max(1.5, r * 0.09);
    canvas.drawCircle(c, r - stroke * 2, Paint()..color = color);
    final rect = Rect.fromCircle(center: c, radius: r - stroke / 2);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final a = t.value * math.pi * 2;
    canvas.drawArc(rect, a, 1.7, false, arc..color = AzColors.accent);
    canvas.drawArc(rect, a + math.pi, 0.9, false, arc..color = AzColors.inkSoft);
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.color != color;
}
