import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// L'étoile à huit branches de la marque.
class AzStar extends StatelessWidget {
  const AzStar({super.key, this.size = 24, this.color = AzColors.accent});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarPainter(color));
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(starPath(size), Paint()..color = color);

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

/// Contour de l'étoile de marque, inscrit dans [size].
Path starPath(Size size) {
  final c = size.center(Offset.zero);
  final path = Path();
  for (var i = 0; i < 16; i++) {
    final a = i * math.pi / 8 - math.pi / 2;
    final r = size.width / 2 * (i.isEven ? 1 : 0.68);
    final p = c + Offset(math.cos(a), math.sin(a)) * r;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// « ✸ Azura »
class BrandName extends StatelessWidget {
  const BrandName({super.key, this.color = AzColors.ink, this.size = 18});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AzStar(size: size * 1.35),
      SizedBox(width: size * 0.5),
      Flexible(
        child: Text(
          'Azura',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AzTheme.mono(size, color: color),
        ),
      ),
    ],
  );
}

/// Marque du réseau de la carte.
class NetworkMark extends StatelessWidget {
  const NetworkMark({super.key, required this.visa, required this.color, this.size = 22});

  final bool visa;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => visa
      ? Text(
          'VISA',
          textScaler: TextScaler.noScaling,
          style: AzTheme.display(
            size,
            color: color,
            weight: FontWeight.w900,
          ).copyWith(fontStyle: FontStyle.italic, height: 1),
        )
      : SizedBox(
          width: size * 1.6,
          height: size,
          child: Stack(
            children: [
              CircleAvatar(radius: size / 2, backgroundColor: color),
              Positioned(
                left: size * 0.6,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.55),
                  ),
                ),
              ),
            ],
          ),
        );
}

/// Recolore en rouge les animations bleues fournies.
class RedTint extends StatelessWidget {
  const RedTint({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: const ColorFilter.matrix([
      0, 0, 1, 0, 0, //
      0, 0.55, 0, 0, 0, //
      0.9, 0.1, 0, 0, 0, //
      0, 0, 0, 1, 0,
    ]),
    child: child,
  );
}
