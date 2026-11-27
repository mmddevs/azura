import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

import '../../../domain/models/models.dart';
import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// La mise en scène du succès, sur une seule horloge de 2,8 s :
/// le paiement se joue, le sceau claque avec les confettis, le montant monte,
/// puis le reçu glisse à sa place. Les boutons restent utilisables tout du long.
class SuccessView extends StatefulWidget {
  const SuccessView(this.tx, {super.key});

  final BankTransaction tx;

  @override
  State<SuccessView> createState() => _SuccessViewState();
}

class _SuccessViewState extends State<SuccessView> with TickerProviderStateMixin {
  late final _timeline = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final _payment = AnimationController(vsync: this);
  bool _burst = false;
  bool _started = false;

  /// Instant du claquement du sceau, en part de la chronologie.
  static const _impact = 0.30;

  /// Dernière image où la coche de l'animation est pleinement visible.
  static const _checkFrame = 80 / 120.85;

  @override
  void initState() {
    super.initState();
    _timeline.addListener(() {
      if (!_burst && _timeline.value >= _impact) {
        _burst = true;
        HapticFeedback.heavyImpact();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    reduceMotion(context) ? _timeline.value = 1 : _timeline.forward();
  }

  @override
  void dispose() {
    _timeline.dispose();
    _payment.dispose();
    super.dispose();
  }

  double _phase(double from, double to, [Curve curve = Curves.easeOutQuint]) =>
      curve.transform(((_timeline.value - from) / (to - from)).clamp(0.0, 1.0));

  Widget _rise(double t, Widget child, [double distance = 30]) => Opacity(
    opacity: t.clamp(0.0, 1.0),
    child: Transform.translate(offset: Offset(0, (1 - t) * distance), child: child),
  );

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    return AnimatedBuilder(
      animation: _timeline,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _SkyBurst(_phase(0, 0.5), _phase(_impact, 1, Curves.linear))),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AzTheme.gutter),
              child: Column(
                children: [
                  SizedBox(
                    height: 250,
                    width: 330,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Transform.scale(
                            scale: 0.75 + 0.25 * _phase(0, 0.35, Curves.easeOutBack),
                            child: ExcludeSemantics(
                              child: RedTint(
                                child: Lottie.asset(
                                  'assets/lottie/payment.json',
                                  controller: _payment,
                                  onLoaded: (c) {
                                    if (!mounted) return;
                                    if (reduceMotion(context)) {
                                      _payment.value = _checkFrame;
                                    } else {
                                      _payment
                                        ..duration = c.duration * 0.8
                                        ..animateTo(_checkFrame);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 34,
                          bottom: 4,
                          child: _Seal(
                            pop: _phase(_impact, _impact + 0.22, Curves.elasticOut),
                            draw: _phase(_impact + 0.05, _impact + 0.22),
                            ring: _phase(_impact, _impact + 0.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  _rise(
                    _phase(0.34, 0.62),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        'Argent envoyé',
                        textAlign: TextAlign.center,
                        style: AzTheme.display(30),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _rise(
                    _phase(0.40, 0.68),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Fmt.money((-tx.amount * _phase(0.36, 0.72, Curves.easeOutCubic)).round()),
                        style: AzTheme.mono(40, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _rise(
                    _phase(0.52, 0.86),
                    Panel(
                      child: Column(
                        children: [
                          DetailRow('Destinataire', tx.title),
                          DetailRow('Heure', Fmt.time(tx.date)),
                          if (tx.note != null) DetailRow('Motif', tx.note!),
                          const DetailRow('Frais', 'Gratuit'),
                        ],
                      ),
                    ),
                    70,
                  ),
                  const SizedBox(height: 22),
                  _rise(
                    _phase(0.64, 0.95),
                    Column(
                      children: [
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Terminer'),
                        ),
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: () => showTransaction(context, tx),
                          child: const Text('Voir le reçu'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          IgnorePointer(child: CustomPaint(painter: _Confetti(_phase(_impact, 1, Curves.linear)))),
        ],
      ),
    );
  }
}

class _Seal extends StatelessWidget {
  const _Seal({required this.pop, required this.draw, required this.ring});

  final double pop, draw, ring;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 92,
    height: 92,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (ring > 0 && ring < 1)
          Transform.scale(
            scale: 1 + ring * 1.4,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AzColors.accent.withValues(alpha: 0.7 * (1 - ring)),
                  width: 3,
                ),
              ),
            ),
          ),
        Transform.scale(
          scale: pop,
          child: CustomPaint(size: const Size.square(92), painter: _CheckPainter(draw)),
        ),
      ],
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c + const Offset(0, 8),
      r * 0.9,
      Paint()
        ..color = const Color(0x66EF4745)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    canvas.drawCircle(c, r - 6, Paint()..color = AzColors.accent);
    final path = Path()
      ..moveTo(size.width * 0.31, size.height * 0.52)
      ..lineTo(size.width * 0.45, size.height * 0.65)
      ..lineTo(size.width * 0.70, size.height * 0.38);
    for (final m in path.computeMetrics()) {
      canvas.drawPath(
        m.extractPath(0, m.length * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t;
}

class _SkyBurst extends CustomPainter {
  const _SkyBurst(this.open, this.drift);

  final double open, drift;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.24);
    // Des ondes unies qui s'ouvrent depuis le paiement.
    for (var i = 4; i >= 1; i--) {
      canvas.drawCircle(
        c,
        (40.0 + i * 52 + drift * 14) * open,
        Paint()..color = AzColors.accent.withValues(alpha: 0.04 * open),
      );
    }
  }

  @override
  bool shouldRepaint(_SkyBurst old) => old.open != open || old.drift != drift;
}

/// Confettis projetés depuis le sceau, puis tirés par la gravité.
class _Confetti extends CustomPainter {
  const _Confetti(this.t);

  final double t;

  static const _colors = [
    AzColors.accent,
    AzColors.ink,
    Color(0xFFF9BCBB),
    AzColors.accentDeep,
    Color(0xFFFFC857),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final random = math.Random(7);
    final origin = Offset(size.width * 0.62, size.height * 0.30);
    final s = t * 1.9; // secondes écoulées depuis l'impact
    for (var i = 0; i < 90; i++) {
      final angle = -math.pi / 2 + (random.nextDouble() - 0.5) * math.pi * 1.7;
      final speed = 130 + random.nextDouble() * 330;
      final travel = (1 - math.exp(-2.6 * s)) / 2.6;
      final p =
          origin +
          Offset(
            math.cos(angle) * speed * travel,
            math.sin(angle) * speed * travel + 190 * s * s * 0.8,
          );
      final spin = random.nextDouble() * 6 + s * (random.nextDouble() * 14 - 7);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 9, height: i % 3 == 0 ? 9 : 5),
          Radius.circular(i % 3 == 0 ? 5 : 1.5),
        ),
        Paint()..color = _colors[i % _colors.length].withValues(alpha: (1 - t * t).clamp(0, 1)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}
