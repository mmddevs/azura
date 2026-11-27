import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../cards/cards_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../stats/stats_screen.dart';
import '../transfer/transfer_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  /// 0 accueil, 2 analyses, 3 réglages. « Envoyer » (1) ouvre un écran à part.
  int _index = 0;

  void _openCards(int card) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => CardsScreen(initialIndex: card)));

  void _select(int i) {
    if (i == 1) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TransferScreen()));
    } else {
      setState(() => _index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_index) {
      2 => const StatsScreen(),
      3 => ProfileScreen(onOpenCards: () => _openCards(0)),
      _ => HomeScreen(onOpenCard: _openCards),
    };
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 320),
            switchInCurve: Curves.easeOutQuint,
            // L'ancienne page s'efface vite : deux écrans ne se superposent pas.
            switchOutCurve: const Interval(0.6, 1),
            child: KeyedSubtree(key: ValueKey(_index), child: page),
          ),
        ),
      ),
      bottomNavigationBar: _NavBar(index: _index, onSelect: _select),
    );
  }
}

/// Barre blanche à quatre onglets, comme sur la maquette.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.swap_horiz_rounded, Icons.swap_horiz_rounded, 'Envoyer'),
    (Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, 'Analyses'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Réglages'),
  ];

  @override
  Widget build(BuildContext context) {
    // Marge de secours quand le système ne fournit aucun inset (web, PWA).
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AzColors.surface,
        border: Border(top: BorderSide(color: Color(0xFFEDEDF0))),
      ),
      padding: EdgeInsets.fromLTRB(8, 8, 8, inset > 0 ? inset : 14),
      child: Row(
        children: [
          for (final (i, item) in _items.indexed)
            Expanded(
              child: Semantics(
                selected: i == index,
                child: Pressable(
                  label: item.$3,
                  onTap: () => onSelect(i),
                  scale: 0.9,
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                          child: Icon(
                            i == index ? item.$2 : item.$1,
                            key: ValueKey(i == index),
                            size: 25,
                            color: i == index ? AzColors.accent : AzColors.inkSoft,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.$3,
                          maxLines: 1,
                          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                            color: i == index ? AzColors.ink : AzColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
