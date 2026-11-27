import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/card_face.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../view_models/bank_view_model.dart';
import '../activity/activity_screen.dart';

/// Marque, solde total, cartes, puis le panneau des transactions qui les recouvre.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenCard});

  final ValueChanged<int> onOpenCard;

  static const _cardWidth = 190.0;

  /// Hauteur des cartes cachée sous le panneau.
  static const _overlap = 56.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    const cardHeight = _cardWidth / CardFace.ratio;

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                const Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: BrandName()),
                ),
                CircleIconButton(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  badge: true,
                  onTap: () => _showNotifications(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Reveal(
            delay: 60,
            child: Column(
              children: [
                const Text('Solde total', style: TextStyle(color: AzColors.inkSoft, fontSize: 15)),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: vm.hideBalance
                        ? Text('•••••• €', style: AzTheme.mono(40))
                        : RollingNumber('${Fmt.units(vm.balance)} €', style: AzTheme.mono(40)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 34),
          // Les cartes dépassent de leur place : le panneau passe par-dessus.
          SizedBox(
            height: cardHeight - _overlap,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  for (final (i, card) in vm.cards.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 20),
                      child: SizedBox(
                        width: _cardWidth,
                        height: cardHeight - _overlap,
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          minHeight: cardHeight,
                          maxHeight: cardHeight,
                          child: Reveal(
                            delay: 160 + i.clamp(0, 3) * 120,
                            offset: 70,
                            child: Pressable(
                              label:
                                  'Gérer ${card.label}, solde ${Fmt.money(card.balance)}'
                                  '${card.frozen ? ', gelée' : ''}',
                              onTap: () => onOpenCard(i),
                              scale: 0.96,
                              child: ExcludeSemantics(
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(0x1417171A),
                                        blurRadius: 26,
                                        offset: Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: CardFace(card),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Reveal(
            delay: 360,
            offset: 90,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AzColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(color: Color(0x1217171A), blurRadius: 24, offset: Offset(0, -6)),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4D4D9),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 12, 0, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Transactions',
                              style: AzTheme.display(21, weight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(
                              context,
                            ).push(MaterialPageRoute<void>(builder: (_) => const ActivityScreen())),
                            style: TextButton.styleFrom(foregroundColor: AzColors.inkSoft),
                            child: const Text('Tout voir'),
                          ),
                        ],
                      ),
                    ),
                    for (final t in vm.transactions.take(8)) TransactionTile(t),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _showNotifications(BuildContext context) {
  const items = [
    (Icons.south_west_rounded, 'Salaire reçu', 'Votre virement employeur est arrivé.'),
    (Icons.bolt_rounded, 'Facture EDF payée', 'Le paiement a bien été pris en compte.'),
    (Icons.shield_rounded, 'Conseil sécurité', 'Gelez une carte en un geste si vous l’égarez.'),
  ];
  showSheet(
    context,
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Notifications', style: AzTheme.display(22)),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final (i, n) in items.indexed)
                Reveal(
                  delay: 120 + i * 80,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AzColors.ink,
                      child: Icon(n.$1, color: Colors.white, size: 20),
                    ),
                    title: Text(n.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(n.$3, style: const TextStyle(color: AzColors.inkSoft)),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
