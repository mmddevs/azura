import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../domain/models/models.dart';
import 'card_face.dart';
import 'theme.dart';
import 'widgets.dart';

/// Carrousel de cartes verticales en profondeur : les voisines pivotent et
/// reculent, la carte centrale se retourne au toucher.
class CardCarousel extends StatefulWidget {
  const CardCarousel({
    super.key,
    required this.cards,
    required this.selected,
    required this.showBack,
    required this.onChanged,
    required this.onFlip,
  });

  final List<BankCard> cards;
  final int selected;
  final bool showBack;
  final ValueChanged<int> onChanged;
  final VoidCallback onFlip;

  @override
  State<CardCarousel> createState() => _CardCarouselState();
}

class _CardCarouselState extends State<CardCarousel> with SingleTickerProviderStateMixin {
  PageController? _pages;
  double _fraction = 0;

  /// Entrée : les cartes s'ouvrent en éventail depuis le bas.
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();

  @override
  void dispose() {
    _pages?.dispose();
    _intro.dispose();
    super.dispose();
  }

  PageController _controller(double fraction) {
    if (_pages == null || (fraction - _fraction).abs() > 0.001) {
      final old = _pages;
      _fraction = fraction;
      _pages = PageController(initialPage: widget.selected, viewportFraction: fraction);
      // L'ancien contrôleur est libéré une fois la nouvelle vue construite.
      if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    return _pages!;
  }

  void _go(int page) {
    if (page < 0 || page >= widget.cards.length) return;
    _pages?.animateToPage(
      page,
      duration: Duration(milliseconds: reduceMotion(context) ? 1 : 520),
      curve: Curves.easeOutQuint,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = MediaQuery.sizeOf(context);
      final cardHeight = math.min(380.0, math.max(260.0, screen.height * 0.44));
      final cardWidth = math.min(cardHeight * CardFace.ratio, box.maxWidth * 0.68);
      final fraction = ((cardWidth + 14) / box.maxWidth).clamp(0.3, 0.8);
      final controller = _controller(fraction);
      final still = reduceMotion(context);

      return Semantics(
        customSemanticsActions: {
          const CustomSemanticsAction(label: 'Carte suivante'): () => _go(widget.selected + 1),
          const CustomSemanticsAction(label: 'Carte précédente'): () => _go(widget.selected - 1),
        },
        child: SizedBox(
          height: cardWidth / CardFace.ratio + 56,
          child: PageView.builder(
            controller: controller,
            clipBehavior: Clip.none,
            itemCount: widget.cards.length,
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              widget.onChanged(i);
            },
            itemBuilder: (context, i) => AnimatedBuilder(
              animation: Listenable.merge([controller, _intro]),
              builder: (context, _) {
                final page = controller.hasClients && controller.position.hasContentDimensions
                    ? controller.page ?? widget.selected.toDouble()
                    : widget.selected.toDouble();
                final d = still ? 0.0 : (i - page).clamp(-1.5, 1.5);
                final away = d.abs().clamp(0.0, 1.0);
                final intro = still ? 1.0 : Curves.easeOutBack.transform(_intro.value);
                final card = widget.cards[i];
                final centered = i == widget.selected;

                return Center(
                  child: Opacity(
                    opacity: 1 - away * 0.28,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..translateByDouble(-d * 10, away * 20 + (1 - intro) * (120 + i * 24), 0, 1)
                        ..rotateY(-d * 0.55)
                        ..rotateZ(d * 0.05 + (1 - intro) * d * 0.5)
                        ..scaleByDouble(1 - away * 0.12, 1 - away * 0.12, 1, 1),
                      child: SizedBox(
                        width: cardWidth,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AzColors.ink.withValues(alpha: 0.18 * (1 - away)),
                                blurRadius: 30,
                                offset: const Offset(0, 18),
                                spreadRadius: -6,
                              ),
                            ],
                          ),
                          child: centered
                              ? FlipCard(
                                  card: card,
                                  showBack: widget.showBack,
                                  onTap: widget.onFlip,
                                )
                              : GestureDetector(
                                  onTap: () => _go(i),
                                  child: ExcludeSemantics(child: CardFace(card)),
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}
