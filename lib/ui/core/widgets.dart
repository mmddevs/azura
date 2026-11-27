import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/models.dart';
import 'format.dart';
import 'theme.dart';

/// Vrai quand le système demande de réduire les animations.
bool reduceMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Retour tactile : légère compression au toucher, avec sémantique de bouton.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.label, this.scale = 0.96});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _focused = false;

  void _set(bool v) => setState(() => _down = v);

  void _activate() {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: enabled ? () => _set(false) : null,
          onTap: enabled ? _activate : null,
          child: AnimatedScale(
            scale: _down && !reduceMotion(context) ? widget.scale : 1,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: _focused ? Border.all(color: AzColors.accent, width: 2) : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bloc blanc arrondi : l'unique conteneur de l'application.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = AzColors.surface,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(AzTheme.radius),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 12),
    child: Row(
      children: [
        Expanded(child: Text(title, style: AzTheme.display(20))),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.initials, required this.color, this.size = 48});

  final String initials;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Text(initials, style: AzTheme.display(size * 0.34, color: Colors.white)),
  );
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Pressable(
      label: label,
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(color: AzColors.surface, shape: BoxShape.circle),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: AzColors.ink, size: 22),
            if (badge)
              const Positioned(
                top: 12,
                right: 13,
                child: CircleAvatar(radius: 4, backgroundColor: AzColors.accent),
              ),
          ],
        ),
      ),
    ),
  );
}

class TransactionTile extends StatelessWidget {
  const TransactionTile(this.tx, {super.key});

  final BankTransaction tx;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => showTransaction(context, tx),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: AzColors.ink, shape: BoxShape.circle),
              child: Icon(tx.category.icon, color: Colors.white, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    tx.category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: AzColors.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.32),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${tx.isIncome ? '+' : '-'} ${Fmt.money(tx.amount.abs())}',
                  style: AzTheme.mono(13.5, color: tx.isIncome ? AzColors.success : AzColors.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AzColors.inkSoft)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

Future<void> showSheet(BuildContext context, Widget child) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      AzTheme.gutter,
      0,
      AzTheme.gutter,
      24 + MediaQuery.viewPaddingOf(context).bottom,
    ),
    child: SizedBox(width: double.infinity, child: child),
  ),
);

void showTransaction(BuildContext context, BankTransaction tx) {
  showSheet(
    context,
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: tx.category.color.withValues(alpha: 0.12),
          child: Icon(tx.category.icon, color: tx.category.color, size: 30),
        ),
        const SizedBox(height: 12),
        Text(tx.title, textAlign: TextAlign.center, style: AzTheme.display(22)),
        const SizedBox(height: 6),
        FittedBox(child: Text(Fmt.signed(tx.amount), style: AzTheme.mono(32))),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            children: [
              DetailRow('Catégorie', tx.category.label),
              DetailRow('Date', '${Fmt.day(tx.date, DateTime.now())}, ${Fmt.time(tx.date)}'),
              if (tx.note != null) DetailRow('Motif', tx.note!),
              const DetailRow('Statut', 'Terminé'),
            ],
          ),
        ),
      ],
    ),
  );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Le grand bouton de la maquette : libellé à gauche, flèche à droite.
class ArrowButton extends StatelessWidget {
  const ArrowButton({
    super.key,
    required this.label,
    required this.onTap,
    this.background = AzColors.ink,
    this.foreground = Colors.white,
  });

  final String label;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = enabled ? foreground : AzColors.inkSoft;
    return Pressable(
      label: label,
      onTap: onTap,
      scale: 0.97,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          decoration: BoxDecoration(
            color: enabled ? background : AzColors.line,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: fg, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

/// Coordonnées bancaires à partager.
void showReceive(BuildContext context, {required String owner, required String iban}) {
  var copied = false;
  showSheet(
    context,
    StatefulBuilder(
      builder: (context, setState) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Recevoir de l’argent', style: AzTheme.display(22)),
          const SizedBox(height: 6),
          const Text(
            'Partagez ces coordonnées avec la personne qui vous paie.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AzColors.inkSoft),
          ),
          const SizedBox(height: 18),
          Panel(
            child: Column(
              children: [
                DetailRow('Titulaire', owner),
                DetailRow('IBAN', iban),
                const DetailRow('Banque', 'Azura (démo)'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: iban));
              setState(() => copied = true);
            },
            icon: Icon(copied ? Icons.check_rounded : Icons.copy_rounded),
            label: Text(copied ? 'IBAN copié' : 'Copier l’IBAN'),
          ),
        ],
      ),
    ),
  );
}
