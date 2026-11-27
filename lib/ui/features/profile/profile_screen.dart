import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../view_models/bank_view_model.dart';
import '../activity/activity_screen.dart';
import '../assistant/assistant_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.onOpenCards});

  final VoidCallback onOpenCards;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _alerts = true;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BankViewModel>();
    final padding = MediaQuery.paddingOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AzTheme.gutter,
        padding.top + 24,
        AzTheme.gutter,
        padding.bottom + 28,
      ),
      children: [
        // Un arc de couleur tourne lentement autour du portrait.
        Center(
          child: Reveal(
            scale: 0.6,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Looping(
                  period: const Duration(seconds: 6),
                  builder: (context, t) => RotationTransition(
                    turns: t,
                    child: const SizedBox.square(
                      dimension: 116,
                      child: CircularProgressIndicator(
                        value: 0.72,
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AzColors.line,
                        semanticsLabel: '',
                      ),
                    ),
                  ),
                ),
                const CircleAvatar(radius: 53, backgroundColor: AzColors.bg),
                Avatar(initials: vm.initials, color: AzColors.ink, size: 96),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(vm.ownerName, textAlign: TextAlign.center, style: AzTheme.display(26)),
        Text(
          vm.ownerEmail,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AzColors.inkSoft),
        ),
        const SectionTitle('Préférences'),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.visibility_off_rounded, color: AzColors.accent),
                title: const Text('Masquer le solde'),
                value: vm.hideBalance,
                onChanged: (_) => vm.toggleBalance(),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_rounded, color: AzColors.accent),
                title: const Text('Alertes de paiement'),
                value: _alerts,
                onChanged: (v) => setState(() => _alerts = v),
              ),
              ListTile(
                leading: const Icon(Icons.credit_card_rounded, color: AzColors.accent),
                title: const Text('Mes cartes'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: widget.onOpenCards,
              ),
              ListTile(
                leading: const Icon(Icons.south_west_rounded, color: AzColors.accent),
                title: const Text('Recevoir de l’argent'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showReceive(context, owner: vm.ownerName, iban: vm.iban),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_rounded, color: AzColors.accent),
                title: const Text('Historique'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => const ActivityScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_rounded, color: AzColors.accent),
                title: const Text('Azura IA'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => openAssistant(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        const Text(
          'Azura est une démonstration : aucun argent réel.\nDesigned & Developed by MMD.Dev',
          textAlign: TextAlign.center,
          style: TextStyle(color: AzColors.inkSoft, height: 1.6),
        ),
      ],
    );
  }
}
