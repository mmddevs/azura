import 'package:flutter/material.dart';

import 'widgets.dart';

/// Entrée unique : le contenu monte et apparaît, après [delay] millisecondes.
/// Pas de minuteur : le délai fait partie de la même animation.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = 0, this.offset = 28, this.scale = 1});

  final Widget child;
  final int delay;
  final double offset;
  final double scale;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  static const _length = 650;

  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.delay + _length),
  )..forward();

  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(widget.delay / (widget.delay + _length), 1, curve: Curves.easeOutQuint),
  );

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - t)),
            child: Transform.scale(scale: widget.scale + (1 - widget.scale) * t, child: child),
          ),
        );
      },
    );
  }
}

/// Montant dont chaque chiffre roule comme un compteur.
class RollingNumber extends StatelessWidget {
  const RollingNumber(this.text, {super.key, required this.style});

  /// Texte déjà formaté ; les chiffres roulent, le reste est fixe.
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: '0', style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final size = painter.size;
    painter.dispose();
    final instant = reduceMotion(context);
    final chars = text.characters.toList();

    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < chars.length; i++)
            if (int.tryParse(chars[i]) case final digit?)
              TweenAnimationBuilder<double>(
                // Clé comptée depuis la droite : les unités restent les unités.
                key: ValueKey(chars.length - i),
                tween: Tween(begin: instant ? digit.toDouble() : 0, end: digit.toDouble()),
                duration: Duration(milliseconds: instant ? 0 : 900 + (i * 70).clamp(0, 600)),
                curve: Curves.easeOutQuart,
                builder: (context, value, _) {
                  final low = value.floor();
                  final f = value - low;
                  return SizedBox(
                    width: size.width,
                    height: size.height,
                    child: ClipRect(
                      child: Stack(
                        children: [
                          Positioned(
                            top: -f * size.height,
                            child: Text('${low % 10}', style: style),
                          ),
                          if (f > 0)
                            Positioned(
                              top: (1 - f) * size.height,
                              child: Text('${(low + 1) % 10}', style: style),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              )
            else
              Text(chars[i], style: style),
        ],
      ),
    );
  }
}

/// Horloge en boucle de 0 à 1, arrêtée si les animations sont réduites.
class Looping extends StatefulWidget {
  const Looping({super.key, required this.period, required this.builder});

  final Duration period;
  final Widget Function(BuildContext context, Animation<double> t) builder;

  @override
  State<Looping> createState() => _LoopingState();
}

class _LoopingState extends State<Looping> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
