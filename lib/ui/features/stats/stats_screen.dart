import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/models.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../view_models/bank_view_model.dart';

/// Les trois teintes unies des segments d'une journée, de la plus grosse
/// dépense à la plus petite.
const _segments = [AzColors.ink, AzColors.accent, Color(0xFFF9BCBB)];

/// Regroupe au-delà de deux catégories : trois segments restent lisibles.
List<(String, int)> _topThree(List<MapEntry<TxCategory, int>> entries) {
  if (entries.length <= 3) return [for (final e in entries) (e.key.label, e.value)];
  return [
    for (final e in entries.take(2)) (e.key.label, e.value),
    ('Autres', entries.skip(2).fold(0, (s, e) => s + e.value)),
  ];
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  bool _monthly = false;
  int _day = 6;
  TxCategory? _focus;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    final padding = MediaQuery.paddingOf(context);
    final week = vm.week;
    final day = week[_day];
    final list = _monthly
        ? vm.transactions.where((t) => !t.isIncome && t.category == _focus).toList()
        : vm.transactionsOn(day);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AzTheme.gutter,
        padding.top + 16,
        AzTheme.gutter,
        padding.bottom + 28,
      ),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Text('Vos dépenses', style: AzTheme.display(30, weight: FontWeight.w800)),
            _Toggle(
              monthly: _monthly,
              onChanged: (v) => setState(() {
                _monthly = v;
                _focus = null;
              }),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 360),
          switchInCurve: Curves.easeOutQuint,
          switchOutCurve: const Interval(0.6, 1),
          child: _monthly
              ? _Month(
                  key: const ValueKey('month'),
                  focus: _focus,
                  onFocus: (c) => setState(() => _focus = _focus == c ? null : c),
                )
              : _Week(
                  key: const ValueKey('week'),
                  selected: _day,
                  onSelect: (i) => setState(() => _day = i),
                ),
        ),
        if (!_monthly || _focus != null) ...[
          SectionTitle(_monthly ? _focus!.label : Fmt.dayTitle(day)),
          Panel(
            padding: const EdgeInsets.all(8),
            child: list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Aucune opération ce jour-là.'),
                  )
                : Column(
                    children: [
                      for (final (i, t) in list.indexed)
                        Reveal(key: ValueKey(t.id), delay: i * 60, child: TransactionTile(t)),
                    ],
                  ),
          ),
        ],
        const SectionTitle('Épargne'),
        _Savings(saved: vm.savings, goal: vm.savingsGoal),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.monthly, required this.onChanged});

  final bool monthly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: AzColors.surface, borderRadius: BorderRadius.circular(30)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (value, label) in [(false, 'Semaine'), (true, 'Mois')])
          Semantics(
            selected: monthly == value,
            child: Pressable(
              onTap: () => onChanged(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: monthly == value ? AzColors.ink : AzColors.ink.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: monthly == value ? Colors.white : AzColors.inkSoft,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Sept barres : grises au repos, la journée choisie se découpe en segments.
class _Week extends StatelessWidget {
  const _Week({super.key, required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  static const _height = 190.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    final week = vm.week;
    final days = [for (final d in week) vm.spendingOn(d)];
    final totals = [for (final d in days) d.fold(0, (s, e) => s + e.value)];
    final max = totals.fold(1, math.max);
    final parts = _topThree(days[selected]);
    final still = reduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
          child: Column(
            children: [
              Semantics(
                liveRegion: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Fmt.money(totals[selected]), style: AzTheme.mono(26)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Semantics(
                        selected: i == selected,
                        child: Pressable(
                          label: '${Fmt.dayTitle(week[i])} : ${Fmt.money(totals[i])}',
                          onTap: () => onSelect(i),
                          scale: 0.94,
                          child: ExcludeSemantics(
                            child: Column(
                              children: [
                                SizedBox(
                                  height: _height,
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween(
                                        begin: 0,
                                        end: math.max(14, _height * totals[i] / max),
                                      ),
                                      duration: Duration(milliseconds: still ? 0 : 500 + i * 80),
                                      curve: Curves.easeOutBack,
                                      builder: (context, h, _) => _Bar(
                                        height: math.max(0, h),
                                        parts: i == selected ? _topThree(days[i]) : const [],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    Fmt.weekday(week[i]),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: i == selected ? FontWeight.w800 : FontWeight.w500,
                                      color: i == selected ? AzColors.ink : AzColors.inkSoft,
                                    ),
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
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, p) in parts.indexed)
              Reveal(
                key: ValueKey('$selected-${p.$1}'),
                delay: i * 70,
                scale: 0.8,
                offset: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _segments[i],
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '${p.$1}  ${Fmt.short(p.$2)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: i == 2 ? AzColors.ink : Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.parts});

  final double height;
  final List<(String, int)> parts;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    constraints: const BoxConstraints(maxWidth: 46),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: AzColors.bg, borderRadius: BorderRadius.circular(12)),
    child: parts.isEmpty
        ? null
        : Column(
            verticalDirection: VerticalDirection.up,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, p) in parts.indexed)
                Expanded(
                  flex: math.max(1, p.$2),
                  child: ColoredBox(color: _segments[i]),
                ),
            ],
          ),
  );
}

/// Vue du mois : anneau, total au centre, légende à toucher.
class _Month extends StatelessWidget {
  const _Month({super.key, required this.focus, required this.onFocus});

  final TxCategory? focus;
  final ValueChanged<TxCategory> onFocus;

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<BankViewModel>().spendingByCategory;
    final total = entries.fold(0, (s, e) => s + e.value);
    if (total == 0) {
      return const Panel(child: Text('Aucune dépense ce mois-ci pour le moment.'));
    }
    final shown = focus == null ? total : entries.firstWhere((e) => e.key == focus).value;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 230,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: reduceMotion(context) ? 0 : 1300),
              curve: Curves.easeOutQuart,
              builder: (context, t, child) =>
                  CustomPaint(painter: _Donut(entries, total, t, focus), child: child),
              child: Center(
                child: SizedBox(
                  width: 140,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          focus?.label ?? 'Total',
                          style: const TextStyle(color: AzColors.inkSoft),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(Fmt.money(shown), style: AzTheme.mono(22)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 4,
            children: [
              for (final e in entries)
                Semantics(
                  selected: e.key == focus,
                  child: Pressable(
                    onTap: () => onFocus(e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: e.key == focus ? AzColors.tint : AzColors.tint.withValues(alpha: 0),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(radius: 5, backgroundColor: e.key.color),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              e.key.label,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Donut extends CustomPainter {
  _Donut(this.data, this.total, this.progress, this.focus);

  final List<MapEntry<TxCategory, int>> data;
  final int total;
  final double progress;
  final TxCategory? focus;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2 - 16;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: radius);
    var start = -math.pi / 2;
    for (final e in data) {
      final sweep = math.pi * 2 * e.value / total * progress;
      final dim = focus != null && focus != e.key;
      canvas.drawArc(
        rect,
        start,
        math.max(0.001, sweep - 0.035),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = focus == e.key ? 30 : 22
          ..color = e.key.color.withValues(alpha: dim ? 0.25 : 1),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Donut old) =>
      old.progress != progress || old.total != total || old.focus != focus;
}

class _Savings extends StatelessWidget {
  const _Savings({required this.saved, required this.goal});

  final int saved;
  final int goal;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Objectif voyage', style: AzTheme.display(18)),
        const SizedBox(height: 4),
        Text(
          '${Fmt.short(saved)} sur ${Fmt.short(goal)}',
          style: const TextStyle(color: AzColors.inkSoft),
        ),
        const SizedBox(height: 14),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (saved / goal).clamp(0.0, 1.0)),
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 1400),
          curve: Curves.easeOutQuart,
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: 12,
            borderRadius: BorderRadius.circular(8),
            color: AzColors.accent,
            backgroundColor: AzColors.bg,
            semanticsLabel: 'Progression de l’épargne',
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Plus que ${Fmt.short(math.max(0, goal - saved))}',
          style: const TextStyle(color: AzColors.ink),
        ),
      ],
    ),
  );
}
