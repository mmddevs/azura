import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../../../domain/use_cases/agent.dart';
import '../../core/agent_orb.dart';
import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../view_models/bank_view_model.dart';
import '../transfer/transfer_screen.dart';

void openAssistant(BuildContext context, {String? question}) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => AssistantScreen(question: question)));

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.question});

  /// Question posée dès l'ouverture.
  final String? question;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <({String? question, AgentReply? reply})>[];
  Timer? _timer;
  bool _thinking = false;

  static const _suggestions = [
    (Icons.donut_large_rounded, 'Analyse mes dépenses'),
    (Icons.ac_unit_rounded, 'Geler ma carte'),
    (Icons.send_rounded, 'Envoie 50 € à Moussa'),
    (Icons.account_balance_wallet_rounded, 'Quel est mon solde ?'),
  ];

  @override
  void initState() {
    super.initState();
    final q = widget.question;
    if (q != null) WidgetsBinding.instance.addPostFrameCallback((_) => _ask(q));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask(String text) {
    final t = text.trim();
    if (t.isEmpty || _thinking || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _messages.add((question: t, reply: null));
      _thinking = true;
      _input.clear();
    });
    _toEnd();
    _timer = Timer(const Duration(milliseconds: 1100), () {
      final vm = context.read<BankViewModel>();
      final reply = answer(
        t,
        AgentContext(
          balance: vm.balance,
          cards: vm.cards,
          contacts: vm.contacts,
          spending: vm.spendingByCategory,
          iban: vm.iban,
          money: Fmt.money,
        ),
      );
      setState(() {
        _messages.add((question: null, reply: reply));
        _thinking = false;
      });
      _toEnd();
    });
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutQuint,
      );
    }
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AgentOrb(size: 30),
          const SizedBox(width: 10),
          Flexible(child: Text('Azura IA', style: AzTheme.display(19))),
        ],
      ),
    ),
    body: Stack(
      children: [
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(AzTheme.gutter),
                      children: [
                        if (_messages.isEmpty) ..._welcome(context),
                        for (final (i, m) in _messages.indexed)
                          if (m.question != null)
                            _Mine(m.question!, key: ValueKey(i))
                          else
                            _Answer(m.reply!, key: ValueKey(i), onGrow: _toEnd),
                        if (_thinking) const _Thinking(),
                      ],
                    ),
                  ),
                  if (_messages.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: AzTheme.gutter),
                      child: Row(
                        children: [
                          for (final s in _suggestions)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                avatar: Icon(s.$1, size: 16, color: AzColors.accent),
                                label: Text(s.$2),
                                shape: const StadiumBorder(),
                                backgroundColor: AzColors.surface,
                                side: const BorderSide(color: AzColors.line),
                                onPressed: () => _ask(s.$2),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AzTheme.gutter, 8, AzTheme.gutter, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _ask,
                            decoration: const InputDecoration(hintText: 'Demandez à Azura IA'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filled(
                          tooltip: 'Envoyer le message',
                          constraints: const BoxConstraints(minWidth: 54, minHeight: 54),
                          onPressed: () => _ask(_input.text),
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Agent local de démonstration',
                      style: TextStyle(fontSize: 11, color: AzColors.inkSoft),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  List<Widget> _welcome(BuildContext context) => [
    ExcludeSemantics(
      child: Reveal(
        scale: 0.8,
        child: RedTint(
          child: Lottie.asset(
            'assets/lottie/chatbot.json',
            height: 220,
            animate: !reduceMotion(context),
          ),
        ),
      ),
    ),
    Reveal(
      delay: 120,
      child: Text(
        'Que puis-je faire pour vous ?',
        textAlign: TextAlign.center,
        style: AzTheme.display(26),
      ),
    ),
    const SizedBox(height: 18),
    for (final (i, s) in _suggestions.indexed)
      Reveal(
        delay: 220 + i * 70,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Pressable(
            onTap: () => _ask(s.$2),
            scale: 0.98,
            child: Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(s.$1, color: AzColors.accent, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(s.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const Icon(Icons.north_east_rounded, size: 18, color: AzColors.inkSoft),
                ],
              ),
            ),
          ),
        ),
      ),
  ];
}

class _Mine extends StatelessWidget {
  const _Mine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Reveal(
    offset: 18,
    scale: 0.9,
    child: Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        constraints: const BoxConstraints(maxWidth: 290),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: AzColors.accent,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
            bottomLeft: Radius.circular(22),
            bottomRight: Radius.circular(6),
          ),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white, height: 1.4)),
      ),
    ),
  );
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Azura IA réfléchit',
    child: Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          const AgentOrb(size: 32),
          const SizedBox(width: 12),
          Looping(
            period: const Duration(milliseconds: 1100),
            builder: (context, t) => AnimatedBuilder(
              animation: t,
              builder: (context, _) => Row(
                children: [
                  for (var i = 0; i < 3; i++)
                    Transform.translate(
                      offset: Offset(0, -6 * _hop((t.value - i * 0.14) % 1)),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 3),
                        child: CircleAvatar(radius: 4, backgroundColor: AzColors.accent),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  static double _hop(double t) => t < 0.4 ? Curves.easeInOut.transform(1 - (t / 0.2 - 1).abs()) : 0;
}

/// Réponse de l'agent : le texte s'écrit, puis la carte d'action arrive.
class _Answer extends StatefulWidget {
  const _Answer(this.reply, {super.key, required this.onGrow});

  final AgentReply reply;
  final VoidCallback onGrow;

  @override
  State<_Answer> createState() => _AnswerState();
}

class _AnswerState extends State<_Answer>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final _words = widget.reply.text.split(' ');
  late final _typing = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_words.length * 45).clamp(300, 1400)),
  );
  bool _done = false;

  // Une réponse déjà écrite ne se réécrit pas en revenant à l'écran.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _typing.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _done = true);
      widget.onGrow();
    });
  }

  @override
  void dispose() {
    _typing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final card = widget.reply.card;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AgentOrb(size: 32, icon: false),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  label: widget.reply.text,
                  excludeSemantics: true,
                  child: Panel(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: AnimatedBuilder(
                      animation: _typing,
                      builder: (context, _) {
                        final shown = reduceMotion(context)
                            ? _words.length
                            : (_typing.value * _words.length).ceil();
                        return Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: _words.take(shown).join(' ')),
                              // Le reste occupe déjà sa place : la bulle ne saute pas.
                              TextSpan(
                                text: shown < _words.length
                                    ? ' ${_words.skip(shown).join(' ')}'
                                    : '',
                                style: const TextStyle(color: Colors.transparent),
                              ),
                            ],
                          ),
                          style: const TextStyle(height: 1.45),
                        );
                      },
                    ),
                  ),
                ),
                if (_done && card != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Reveal(scale: 0.92, child: _AgentAction(card)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentAction extends StatelessWidget {
  const _AgentAction(this.card);

  final AgentCard card;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    return switch (card) {
      SpendingCard(:final entries, :final total) => Panel(
        child: Column(
          children: [
            for (final (i, e) in entries.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        Text(e.key.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(Fmt.money(e.value), style: AzTheme.display(14)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: e.value / total),
                      duration: Duration(milliseconds: 700 + i * 180),
                      curve: Curves.easeOutQuart,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        color: e.key.color,
                        backgroundColor: AzColors.tint,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      FreezeCard(:final cardId) => FilledButton.icon(
        onPressed: () {
          final c = vm.card(cardId);
          HapticFeedback.mediumImpact();
          vm.updateCard(c.copyWith(frozen: !c.frozen));
          toast(context, c.frozen ? 'Carte réactivée' : 'Carte gelée');
        },
        icon: Icon(vm.card(cardId).frozen ? Icons.lock_open_rounded : Icons.ac_unit_rounded),
        label: Text(vm.card(cardId).frozen ? 'Réactiver la carte' : 'Geler maintenant'),
      ),
      TransferCard(:final contact, :final amount) => FilledButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TransferScreen(contact: contact, amount: amount),
          ),
        ),
        icon: const Icon(Icons.send_rounded),
        label: const Text('Vérifier l’envoi'),
      ),
      IbanCard(:final iban) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(iban, style: AzTheme.display(15)),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: iban));
                if (context.mounted) toast(context, 'IBAN copié');
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copier'),
            ),
          ],
        ),
      ),
    };
  }
}
