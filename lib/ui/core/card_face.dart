import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../domain/models/models.dart';
import 'brand.dart';
import 'format.dart';
import 'theme.dart';
import 'widgets.dart';

/// Carte en deux blocs : le solde en haut, le réseau en bas, et une torsade
/// en relief qui traverse les deux. Composée sur une toile fixe.
class CardFace extends StatelessWidget {
  const CardFace(this.card, {super.key, this.back = false});

  final BankCard card;
  final bool back;

  static const width = 230.0;
  static const height = 330.0;
  static const ratio = width / height;
  static const _split = 170.0;

  static Color _on(Color background) =>
      background.computeLuminance() > 0.5 ? AzColors.ink : Colors.white;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${card.label}, carte ${card.tier} se terminant par ${card.last4}, '
        'solde ${Fmt.money(card.balance)}${card.frozen ? ', gelée' : ''}',
    excludeSemantics: !back,
    child: AspectRatio(
      aspectRatio: ratio,
      child: FittedBox(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: width,
            height: height,
            // Objet dessiné à taille fixe : son texte ne suit pas le zoom système,
            // il est entièrement repris dans le libellé d'accessibilité.
            child: MediaQuery.withNoTextScaling(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (back) _back() else ..._front(),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: card.frozen ? 1 : 0),
                    duration: Duration(milliseconds: reduceMotion(context) ? 0 : 800),
                    curve: Curves.easeInOutCubic,
                    // Le givre gagne la carte depuis le coin, puis se retire.
                    builder: (context, t, child) => t == 0
                        ? const SizedBox.expand()
                        : ClipPath(clipper: _FrostSpread(t), child: child),
                    child: const _Frost(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _front() {
    final top = _on(card.topColor);
    final bottom = _on(card.color);
    final lightTop = top == AzColors.ink;
    return [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: _split,
        child: ColoredBox(color: card.topColor),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: _split,
        bottom: 0,
        child: ColoredBox(color: card.color),
      ),
      Positioned(
        right: -22,
        top: 56,
        width: 150,
        height: 300,
        child: Transform.rotate(
          angle: 0.3,
          child: Image.asset(
            lightTop ? 'assets/art/twist_red.png' : 'assets/art/twist_silver.png',
            excludeFromSemantics: true,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
      Positioned(
        left: 22,
        right: 22,
        top: 22,
        child: Row(
          children: [
            AzStar(size: 24, color: lightTop ? AzColors.accent : Colors.white),
            const Spacer(),
            Text('•• ${card.last4}', style: AzTheme.mono(16, color: top)),
          ],
        ),
      ),
      Positioned(
        left: 22,
        top: 82,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 160,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${Fmt.units(card.balance)}\u00A0€',
                  style: AzTheme.mono(40, color: top),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              card.tier,
              style: AzTheme.display(
                17,
                color: top.withValues(alpha: lightTop ? 0.5 : 0.75),
                weight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      Positioned(
        left: 22,
        top: _split + 28,
        child: NetworkMark(visa: card.visa, color: bottom),
      ),
      Positioned(
        left: 22,
        bottom: 20,
        width: 130,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              card.holder,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AzTheme.mono(13, color: bottom),
            ),
            Text(card.expiry, style: AzTheme.mono(13, color: bottom)),
          ],
        ),
      ),
    ];
  }

  Widget _back() {
    final fg = _on(card.color);
    return ColoredBox(
      color: card.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 28),
          Container(height: 44, color: const Color(0xFF000000)),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final group in card.number.split(' '))
                  FittedBox(
                    child: Text(group, style: AzTheme.mono(28, color: fg)),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _field('Expire', card.expiry, fg),
                    const SizedBox(width: 36),
                    _field('CVV', card.cvv, fg),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, String value, Color fg) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AzTheme.display(12, color: fg)),
      Text(value, style: AzTheme.mono(18, color: fg)),
    ],
  );
}

/// Carte qui pivote en 3D pour révéler son dos.
class FlipCard extends StatelessWidget {
  const FlipCard({super.key, required this.card, required this.showBack, this.onTap});

  final BankCard card;
  final bool showBack;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: showBack ? 'Masquer les détails de la carte' : 'Afficher les détails de la carte',
    onTap: onTap,
    scale: 0.98,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: showBack ? 1 : 0),
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 620),
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) {
        final back = t > 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(math.pi * (back ? t - 1 : t))
            // La carte se soulève pendant qu'elle pivote.
            ..scaleByDouble(
              1 + math.sin(t * math.pi) * 0.08,
              1 + math.sin(t * math.pi) * 0.08,
              1,
              1,
            ),
          child: CardFace(card, back: back),
        );
      },
    ),
  );
}

/// Effet de givre posé sur une carte gelée.
class _Frost extends StatelessWidget {
  const _Frost();

  @override
  Widget build(BuildContext context) => BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
    child: Container(
      color: const Color(0x99E8F5FF),
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(color: AzColors.ink, borderRadius: BorderRadius.circular(40)),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.ac_unit_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text(
              'Carte gelée',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _FrostSpread extends CustomClipper<Path> {
  const _FrostSpread(this.t);

  final double t;

  @override
  Path getClip(Size size) => Path()
    ..addOval(Rect.fromCircle(center: Offset(size.width, 0), radius: size.longestSide * 1.25 * t));

  @override
  bool shouldReclip(_FrostSpread old) => old.t != t;
}
