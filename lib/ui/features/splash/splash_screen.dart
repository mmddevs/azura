import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

import '../../core/brand.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../onboarding/onboarding_screen.dart';

/// Préchargeur : les orbites s'ouvrent, l'étoile se dessine puis se remplit, le nom
/// monte lettre par lettre, puis l'application apparaît par un cercle.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  static const _background = Color(0xFF161617);
  static const _soft = Color(0xFFA6A7AE);

  late final _timeline = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _timeline.addStatusListener((s) {
      if (s.isCompleted) _leave();
    });
    _timeline.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reduceMotion(context) && !_loop.isAnimating) _loop.repeat();
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    HapticFeedback.lightImpact();
    final still = reduceMotion(context);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration(milliseconds: still ? 200 : 750),
        pageBuilder: (_, _, _) => const OnboardingScreen(),
        transitionsBuilder: (_, a, _, child) {
          if (still) return FadeTransition(opacity: a, child: child);
          return AnimatedBuilder(
            animation: a,
            child: child,
            builder: (context, child) => ClipPath(
              clipper: _CircleReveal(Curves.easeInOutCubic.transform(a.value)),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _timeline.dispose();
    _loop.dispose();
    super.dispose();
  }

  double _phase(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_timeline.value - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _background,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _leave,
          child: Semantics(
            label: 'Azura, chargement. Touchez pour passer.',
            // Même noir que l'écran de bienvenue : le passage est sans couture.
            child: ColoredBox(
              color: _background,
              child: AnimatedBuilder(
                animation: Listenable.merge([_timeline, _loop]),
                builder: (context, _) {
                  final percent = (_phase(0.05, 0.95, Curves.easeInOutCubic) * 100).round();
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _Horizons(_loop.value, still ? 1 : _phase(0, 0.4))),
                      SafeArea(
                        child: Column(
                          children: [
                            const Spacer(flex: 4),
                            CustomPaint(
                              size: const Size(104, 104),
                              painter: _Emblem(
                                still ? 1 : _phase(0.04, 0.5, Curves.easeInOutCubic),
                              ),
                            ),
                            const SizedBox(height: 22),
                            ExcludeSemantics(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (final (i, letter) in 'Azura'.split('').indexed)
                                    _rise(
                                      still ? 1 : _phase(0.28 + i * 0.045, 0.52 + i * 0.045),
                                      Text(letter, style: AzTheme.mono(50, color: Colors.white)),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            _rise(
                              still ? 1 : _phase(0.55, 0.75),
                              Text(
                                'Votre argent, au clair.',
                                style: AzTheme.display(16, color: _soft, weight: FontWeight.w500),
                              ),
                            ),
                            const Spacer(flex: 4),
                            ExcludeSemantics(
                              child: Column(
                                children: [
                                  RedTint(
                                    child: Lottie.asset(
                                      'assets/lottie/loading.json',
                                      width: 76,
                                      height: 76,
                                      animate: !still,
                                    ),
                                  ),
                                  Text(
                                    percent < 100 ? 'Préparation de vos comptes' : 'Tout est prêt',
                                    style: AzTheme.display(
                                      14,
                                      color: _soft,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('$percent %', style: AzTheme.mono(17, color: Colors.white)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rise(double t, Widget child) => Opacity(
    opacity: t,
    child: Transform.translate(offset: Offset(0, (1 - t) * 26), child: child),
  );
}

class _CircleReveal extends CustomClipper<Path> {
  const _CircleReveal(this.t);

  final double t;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width / 2, size.height * 0.82);
    return Path()..addOval(Rect.fromCircle(center: center, radius: size.longestSide * 1.1 * t));
  }

  @override
  bool shouldReclip(_CircleReveal old) => old.t != t;
}

/// Le décor : des disques unis qui s'ouvrent derrière le monogramme, des arcs
/// en orbite à des vitesses différentes, et un horizon qui se lève en bas.
class _Horizons extends CustomPainter {
  const _Horizons(this.loop, this.open);

  final double loop;
  final double open;

  /// Rayon, début de l'arc, longueur, tours par cycle (négatif : sens inverse).
  static const _orbits = [
    (96.0, 0.2, 1.9, 1),
    (132.0, 3.4, 1.2, -1),
    (170.0, 1.7, 2.4, 1),
    (212.0, 5.0, 0.9, -1),
    (258.0, 2.6, 1.6, 1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.36);

    // Disques empilés, chacun s'ouvrant un peu après le précédent.
    for (var i = 5; i >= 1; i--) {
      final t = Curves.easeOutCubic.transform(((open * 1.5) - i * 0.1).clamp(0.0, 1.0));
      canvas.drawCircle(
        center,
        (44.0 + i * 46) * t,
        Paint()..color = Colors.white.withValues(alpha: 0.022),
      );
    }

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _orbits.length; i++) {
      final (radius, from, sweep, turns) = _orbits[i];
      final r = radius * (0.6 + 0.4 * open);
      final rect = Rect.fromCircle(center: center, radius: r);
      final start = from + loop * math.pi * 2 * turns;
      // La piste complète, très discrète, puis l'arc qui la parcourt.
      canvas.drawCircle(
        center,
        r,
        ring
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.09 * open),
      );
      // Les deux orbites intérieures croisent le nom : fines, pâles, sans point.
      final inner = radius < 160;
      canvas.drawArc(
        rect,
        start,
        sweep * open,
        false,
        ring
          ..strokeWidth = inner ? 1.2 : (i.isEven ? 2.5 : 1.5)
          ..color = (i.isEven ? AzColors.accent : Colors.white).withValues(
            alpha: (inner ? 0.3 : 0.75) * open,
          ),
      );
      if (inner) continue;
      final head = start + sweep * open;
      canvas.drawCircle(
        center + Offset(math.cos(head), math.sin(head)) * r,
        i.isEven ? 4 : 3,
        Paint()..color = Colors.white.withValues(alpha: open),
      );
    }

    // L'horizon : deux grands dômes unis qui montent depuis le bas.
    for (final (lift, color) in [
      (0.17, const Color(0xFF1E1E21)),
      (0.10, const Color(0xFF0F0F10)),
    ]) {
      final radius = size.width * 1.5;
      final top = size.height * (1 - lift * open) + (1 - open) * 40;
      canvas.drawCircle(Offset(size.width / 2, top + radius), radius, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Horizons old) => old.loop != loop || old.open != open;
}

/// L'étoile de la marque : son contour se trace, puis le rouge la remplit
/// en la faisant tourner à sa place.
class _Emblem extends CustomPainter {
  const _Emblem(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final c = size.center(Offset.zero);
    final fill = Curves.easeOutBack.transform(((t - 0.6) / 0.4).clamp(0.0, 1.0));
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate((1 - Curves.easeOutCubic.transform(t)) * -math.pi / 2)
      ..translate(-c.dx, -c.dy);
    final star = starPath(size);
    for (final m in star.computeMetrics()) {
      canvas.drawPath(
        m.extractPath(0, m.length * (t / 0.7).clamp(0.0, 1.0)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..color = AzColors.accent,
      );
    }
    if (fill > 0) {
      canvas
        ..translate(c.dx, c.dy)
        ..scale(fill)
        ..translate(-c.dx, -c.dy)
        ..drawPath(star, Paint()..color = AzColors.accent);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Emblem old) => old.t != t;
}
