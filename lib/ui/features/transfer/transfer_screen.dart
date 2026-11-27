import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/models.dart';
import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../view_models/bank_view_model.dart';
import 'success_view.dart';

/// Destinataire, carte débitée, montant, confirmation, puis succès.
class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key, this.contact, this.amount});

  final Contact? contact;

  /// Montant prérempli, par exemple préparé par l'agent.
  final int? amount;

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  late Contact _contact = widget.contact ?? context.read<BankViewModel>().contacts.first;

  /// Saisie en euros, avec « , » comme séparateur : « 12,5 ».
  late String _digits = _initial(widget.amount);
  BankTransaction? _done;
  bool _busy = false;
  String? _cardId;

  BankCard _card(BankViewModel vm) => _cardId == null ? vm.payingCard : vm.card(_cardId!);

  static String _initial(int? cents) {
    if (cents == null) return '';
    final rest = cents % 100;
    return rest == 0 ? '${cents ~/ 100}' : '${cents ~/ 100},${rest.toString().padLeft(2, '0')}';
  }

  /// Montant saisi, en centimes.
  int get _amount {
    final parts = _digits.split(',');
    final cents = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    return (int.tryParse(parts[0]) ?? 0) * 100 + int.parse(cents);
  }

  /// Ce que l'utilisateur voit pendant qu'il tape.
  String get _typed {
    final parts = _digits.split(',');
    final units = Fmt.units((int.tryParse(parts[0]) ?? 0) * 100);
    return '$units${parts.length > 1 ? ',${parts[1]}' : ''}\u00A0${Fmt.currency}';
  }

  void _key(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      final comma = _digits.indexOf(',');
      if (key == '<') {
        if (_digits.isNotEmpty) _digits = _digits.substring(0, _digits.length - 1);
      } else if (key == ',') {
        if (comma < 0) _digits = _digits.isEmpty ? '0,' : '$_digits,';
      } else if (comma >= 0) {
        if (_digits.length - comma <= 2) _digits += key;
      } else if (_digits == '0') {
        _digits = key;
      } else if (_digits.length < 7) {
        _digits += key;
      }
    });
  }

  Future<void> _pickContact(BankViewModel vm) => showSheet(
    context,
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('À qui envoyez-vous ?', style: AzTheme.display(22)),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Builder(
            builder: (context) => Column(
              children: [
                for (final c in vm.contacts)
                  ListTile(
                    leading: Avatar(initials: c.initials, color: AzColors.ink, size: 44),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(c.phone),
                    selected: c.name == _contact.name,
                    onTap: () {
                      setState(() => _contact = c);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _confirm() async {
    final to = _contact;
    final amount = _amount;
    final card = _card(context.read<BankViewModel>());
    final ok = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Confirmer l’envoi', style: AzTheme.display(21)),
            const SizedBox(height: 14),
            Panel(
              child: Column(
                children: [
                  DetailRow('À', to.name),
                  DetailRow('Depuis', 'Carte •• ${card.last4}'),
                  DetailRow('Montant', Fmt.money(amount)),
                  const DetailRow('Commission', 'Aucune'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ArrowButton(label: 'Confirmer', onTap: () => Navigator.pop(context, true)),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(foregroundColor: AzColors.inkSoft),
              child: const Text('Annuler'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    // Reste sur « envoi » jusqu'au succès : pas de retour furtif au clavier.
    setState(() => _busy = true);
    try {
      final tx = await context.read<BankViewModel>().send(to, amount, null, card.id);
      if (!mounted) return;
      setState(() => _done = tx);
    } on StateError catch (e) {
      if (mounted) toast(context, '${e.message}. Modifiez le montant ou la carte.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    final Widget body;
    if (_done != null) {
      body = SuccessView(_done!, key: const ValueKey('success'));
    } else if (_busy) {
      body = _Sending(_contact);
    } else {
      body = _form(vm);
    }

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        // Sur le succès, la barre disparaît : le halo occupe tout l'écran.
        appBar: _done != null
            ? null
            : AppBar(
                title: Text(
                  'Envoyer de l’argent',
                  style: AzTheme.display(16, weight: FontWeight.w600),
                ),
                automaticallyImplyLeading: false,
                leading: _busy || !Navigator.canPop(context)
                    ? null
                    : const Padding(
                        padding: EdgeInsets.all(5),
                        child: Material(
                          color: AzColors.surface,
                          shape: CircleBorder(),
                          child: BackButton(),
                        ),
                      ),
              ),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: reduceMotion(context) ? 0 : 380),
                switchInCurve: Curves.easeOutQuint,
                switchOutCurve: const Interval(0.6, 1),
                child: body,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(BankViewModel vm) {
    final c = _contact;
    final card = _card(vm);
    final tooMuch = _amount > card.balance;
    final ready = _amount > 0 && !tooMuch && !card.frozen;
    final still = reduceMotion(context);

    return CustomScrollView(
      key: const ValueKey('amount'),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            children: [
              const SizedBox(height: 10),
              Reveal(
                scale: 0.6,
                child: Pressable(
                  label: 'Changer de destinataire',
                  onTap: () => _pickContact(vm),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AzColors.accent, width: 1.6),
                    ),
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AzColors.ink,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(c.initials, style: AzTheme.display(20, color: Colors.white)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                c.name,
                textAlign: TextAlign.center,
                style: AzTheme.display(15, weight: FontWeight.w600),
              ),
              const SizedBox(height: 18),
              _CardPicker(
                cards: vm.cards,
                selected: card,
                onSelected: (id) => setState(() => _cardId = id),
              ),
              const SizedBox(height: 22),
            ],
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Container(
            decoration: const BoxDecoration(
              color: AzColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
              AzTheme.gutter,
              20,
              AzTheme.gutter,
              14 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: tooMuch ? AzColors.danger : const Color(0xFFDCDCE1),
                          width: 1.4,
                        ),
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              // Le montant rebondit à chaque frappe.
                              TweenAnimationBuilder<double>(
                                key: ValueKey(_digits),
                                tween: Tween(begin: still ? 1 : 1.12, end: 1),
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutBack,
                                builder: (context, scale, child) =>
                                    Transform.scale(scale: scale, child: child),
                                child: Text(
                                  _typed,
                                  key: const ValueKey('amount-value'),
                                  style: AzTheme.mono(26),
                                ),
                              ),
                              const SizedBox(width: 2),
                              // Curseur clignotant.
                              Looping(
                                period: const Duration(milliseconds: 1000),
                                builder: (context, t) => AnimatedBuilder(
                                  animation: t,
                                  builder: (context, _) => Opacity(
                                    opacity: t.value < 0.55 ? 1 : 0,
                                    child: const SizedBox(
                                      width: 2,
                                      height: 28,
                                      child: ColoredBox(color: AzColors.accent),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      card.frozen
                          ? 'Cette carte est gelée : choisissez-en une autre.'
                          : tooMuch
                          ? 'Solde insuffisant : ${Fmt.money(card.balance)} sur la carte'
                          : '0 % de commission. Total ${Fmt.money(_amount)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: tooMuch || card.frozen ? AzColors.danger : AzColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
                Column(
                  children: [
                    for (final row in const [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                      [',', '0', '<'],
                    ])
                      Row(
                        children: [
                          for (final k in row)
                            Expanded(
                              child: Pressable(
                                label: switch (k) {
                                  '<' => 'Effacer',
                                  ',' => 'Virgule',
                                  _ => k,
                                },
                                onTap: () => _key(k),
                                scale: 0.85,
                                child: SizedBox(
                                  height: 56,
                                  child: Center(
                                    child: ExcludeSemantics(
                                      child: k == '<'
                                          ? const Icon(Icons.backspace_outlined, size: 22)
                                          : Text(
                                              k,
                                              style: AzTheme.display(22, weight: FontWeight.w600),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    ArrowButton(label: 'Envoyer l’argent', onTap: ready ? _confirm : null),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// La carte débitée, à changer d'un toucher.
class _CardPicker extends StatelessWidget {
  const _CardPicker({required this.cards, required this.selected, required this.onSelected});

  final List<BankCard> cards;
  final BankCard selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Choisir la carte débitée',
    initialValue: selected.id,
    onSelected: onSelected,
    color: AzColors.surface,
    position: PopupMenuPosition.under,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    itemBuilder: (context) => [
      for (final c in cards)
        PopupMenuItem(
          value: c.id,
          child: Text('${c.label} •• ${c.last4} · ${c.frozen ? 'gelée' : Fmt.money(c.balance)}'),
        ),
    ],
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
      decoration: BoxDecoration(color: AzColors.surface, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NetworkMark(visa: selected.visa, color: AzColors.accent, size: 15),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              '•• ${selected.last4}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AzTheme.mono(13),
            ),
          ),
          const SizedBox(width: 40),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: AzColors.tint, borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          ),
        ],
      ),
    ),
  );
}

/// L'argent voyage : des points partent de vous vers le destinataire.
class _Sending extends StatelessWidget {
  const _Sending(this.to);

  final Contact to;

  @override
  Widget build(BuildContext context) => Center(
    key: const ValueKey('sending'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Row(
            children: [
              Avatar(
                initials: context.read<BankViewModel>().initials,
                color: AzColors.ink,
                size: 64,
              ),
              Expanded(
                child: Looping(
                  period: const Duration(milliseconds: 1100),
                  builder: (context, t) =>
                      CustomPaint(size: const Size(double.infinity, 64), painter: _Flight(t)),
                ),
              ),
              Reveal(
                scale: 0.4,
                child: Avatar(initials: to.initials, color: AzColors.accent, size: 64),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ExcludeSemantics(
          child: RedTint(
            child: Lottie.asset('assets/lottie/loading.json', width: 130, height: 130),
          ),
        ),
        Semantics(liveRegion: true, child: Text('Envoi en cours…', style: AzTheme.display(22))),
      ],
    ),
  );
}

class _Flight extends CustomPainter {
  _Flight(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 5; i++) {
      final k = (t.value + i / 5) % 1;
      final arc = math.sin(k * math.pi);
      canvas.drawCircle(
        Offset(8 + (size.width - 16) * k, size.height / 2 - arc * 26),
        3 + arc * 3,
        Paint()..color = AzColors.accent.withValues(alpha: 0.25 + 0.75 * arc),
      );
    }
  }

  @override
  bool shouldRepaint(_Flight old) => false;
}
