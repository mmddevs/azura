import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/models.dart';
import '../../core/card_carousel.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../view_models/bank_view_model.dart';

class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  late int _selected = widget.initialIndex;
  bool _showBack = false;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    final card = vm.cards[_selected];
    final padding = MediaQuery.paddingOf(context);
    final still = reduceMotion(context);
    Widget gutter(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AzTheme.gutter),
      child: child,
    );

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.all(5),
          child: Material(color: AzColors.surface, shape: CircleBorder(), child: BackButton()),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: padding.bottom + 28),
        children: [
          gutter(
            Row(
              children: [
                Expanded(
                  child: Text('Mes cartes', style: AzTheme.display(32, weight: FontWeight.w800)),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    '${_selected + 1} / ${vm.cards.length}',
                    style: AzTheme.display(16, color: AzColors.inkSoft),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          CardCarousel(
            cards: vm.cards,
            selected: _selected,
            showBack: _showBack,
            onChanged: (i) => setState(() {
              _selected = i;
              _showBack = false;
            }),
            onFlip: () => setState(() => _showBack = !_showBack),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < vm.cards.length; i++)
                AnimatedContainer(
                  duration: Duration(milliseconds: still ? 0 : 320),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _selected ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _selected ? AzColors.ink : const Color(0xFFC6C8D0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Le nom et la dépense de la carte glissent quand on change.
          AnimatedSwitcher(
            duration: Duration(milliseconds: still ? 0 : 380),
            switchInCurve: Curves.easeOutQuint,
            switchOutCurve: const Interval(0.6, 1),
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.45), end: Offset.zero).animate(a),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(card.id),
              children: [
                Text(card.label, textAlign: TextAlign.center, style: AzTheme.display(22)),
                Text(
                  '${Fmt.money(card.balance)} disponibles',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AzColors.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          gutter(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardAction(
                  icon: card.frozen ? Icons.lock_open_rounded : Icons.ac_unit_rounded,
                  label: card.frozen ? 'Dégeler' : 'Geler',
                  semantics: card.frozen ? 'Dégeler la carte' : 'Geler la carte',
                  active: card.frozen,
                  onTap: () {
                    vm.updateCard(card.copyWith(frozen: !card.frozen));
                    toast(
                      context,
                      card.frozen ? 'Carte réactivée' : 'Carte gelée : aucun paiement possible',
                    );
                  },
                ),
                _CardAction(
                  icon: _showBack ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  label: _showBack ? 'Masquer' : 'Détails',
                  active: _showBack,
                  onTap: () => setState(() => _showBack = !_showBack),
                ),
                _CardAction(
                  icon: Icons.copy_rounded,
                  label: 'Copier',
                  semantics: 'Copier le numéro de carte',
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: card.number.replaceAll(' ', '')));
                    if (context.mounted) toast(context, 'Numéro de carte copié');
                  },
                ),
              ],
            ),
          ),
          gutter(const SectionTitle('Plafond mensuel')),
          gutter(
            Reveal(
              key: ValueKey('limit-${card.id}'),
              child: _Limit(key: ValueKey(card.id), card: card),
            ),
          ),
          gutter(const SectionTitle('Réglages')),
          gutter(
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.contactless_rounded, color: AzColors.accent),
                    title: const Text('Paiement sans contact'),
                    value: card.contactless,
                    onChanged: card.frozen
                        ? null
                        : (v) => vm.updateCard(card.copyWith(contactless: v)),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.language_rounded, color: AzColors.accent),
                    title: const Text('Paiements en ligne'),
                    value: card.online,
                    onChanged: card.frozen ? null : (v) => vm.updateCard(card.copyWith(online: v)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.semantics,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final String? semantics;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Pressable(
      label: semantics ?? label,
      onTap: onTap,
      scale: 0.9,
      child: ExcludeSemantics(
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: active ? AzColors.ink : AzColors.surface,
                shape: BoxShape.circle,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                child: Icon(icon, key: ValueKey(icon), color: active ? Colors.white : AzColors.ink),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Limit extends StatefulWidget {
  const _Limit({super.key, required this.card});

  final BankCard card;

  @override
  State<_Limit> createState() => _LimitState();
}

class _LimitState extends State<_Limit> {
  late double _value = widget.card.monthlyLimit.toDouble();

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final ratio = (card.spent / _value).clamp(0.0, 1.0);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RollingNumber(Fmt.money(_value.round()), style: AzTheme.mono(26)),
          ),
          Text(
            '${Fmt.money(card.spent)} dépensés ce mois-ci',
            style: const TextStyle(color: AzColors.inkSoft),
          ),
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 900),
            curve: Curves.easeOutQuart,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: AzColors.tint,
              semanticsLabel: 'Part du plafond utilisée',
            ),
          ),
          Slider(
            min: 20000,
            max: 500000,
            divisions: 48,
            value: _value,
            padding: const EdgeInsets.only(top: 22, left: 10, right: 10),
            semanticFormatterCallback: (v) => Fmt.money(v.round()),
            onChanged: (v) => setState(() => _value = v),
            onChangeEnd: (v) =>
                context.read<BankViewModel>().updateCard(card.copyWith(monthlyLimit: v.round())),
          ),
        ],
      ),
    );
  }
}
