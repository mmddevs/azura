import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../view_models/bank_view_model.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final _search = TextEditingController();
  String _filter = 'Tout';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    final q = _search.text.trim().toLowerCase();
    final list = vm.transactions.where((t) {
      if (_filter == 'Reçus' && !t.isIncome) return false;
      if (_filter == 'Dépenses' && t.isIncome) return false;
      return q.isEmpty ||
          '${t.title} ${t.category.label} ${t.note ?? ''}'.toLowerCase().contains(q);
    }).toList();

    final days = <String, List<Widget>>{};
    for (final t in list) {
      days.putIfAbsent(Fmt.day(t.date, DateTime.now()), () => []).add(TransactionTile(t));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AzTheme.gutter,
              8,
              AzTheme.gutter,
              24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Rechercher une opération',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: q.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Effacer la recherche',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(_search.clear),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  for (final f in ['Tout', 'Reçus', 'Dépenses'])
                    ButtonSegment(value: f, label: Text(f)),
                ],
                selected: {_filter},
                onSelectionChanged: (s) => setState(() => _filter = s.first),
              ),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 64),
                  child: Column(
                    children: [
                      Icon(Icons.search_off_rounded, size: 48, color: AzColors.inkSoft),
                      SizedBox(height: 12),
                      Text(
                        'Aucune opération trouvée.\nEssayez un autre mot ou retirez le filtre.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AzColors.inkSoft),
                      ),
                    ],
                  ),
                ),
              for (final (i, day) in days.entries.indexed)
                Reveal(
                  key: ValueKey('$_filter-${day.key}'),
                  delay: i.clamp(0, 4) * 80,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(day.key),
                      Panel(
                        padding: const EdgeInsets.all(8),
                        child: Column(children: day.value),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
