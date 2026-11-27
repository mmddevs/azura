import 'package:azura/app.dart';
import 'package:azura/data/repositories/bank_repository.dart';
import 'package:azura/domain/use_cases/agent.dart';
import 'package:azura/ui/core/format.dart';
import 'package:azura/ui/core/theme.dart';
import 'package:azura/ui/features/onboarding/onboarding_screen.dart';
import 'package:azura/ui/features/shell/shell_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> settle(WidgetTester tester, [int steps = 14]) async {
  // Des animations tournent en boucle : pumpAndSettle ne se terminerait pas.
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> boot(
  WidgetTester tester, {
  Size size = const Size(393, 852),
  double scale = 1,
  Widget home = const ShellScreen(),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(AzuraApp(home: home));
  await settle(tester, 25);
}

Future<void> tapLabel(WidgetTester tester, Pattern label) async {
  await tester.tap(find.bySemanticsLabel(label).first);
  await settle(tester);
}

/// Fait défiler jusqu'à rendre [finder] touchable.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  }
  await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.4);
  await settle(tester);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await reveal(tester, find.text(text));
  await tester.tap(find.text(text).first);
  await settle(tester);
}

Future<void> back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton).last);
  await settle(tester);
}

AgentContext context(BankRepository repo) => AgentContext(
  balance: repo.balance,
  cards: repo.cards,
  contacts: repo.contacts,
  spending: const [],
  iban: repo.iban,
  money: (v) => '$v',
);

Future<void> sendFlow(WidgetTester tester, List<String> keys) async {
  for (final k in keys) {
    await reveal(tester, find.bySemanticsLabel(k));
    await tapLabel(tester, k);
  }
  await reveal(tester, find.bySemanticsLabel('Envoyer l’argent'));
  await tapLabel(tester, 'Envoyer l’argent');
  await tapLabel(tester, 'Confirmer');
  await tester.pump(const Duration(seconds: 2));
  await settle(tester, 40);
}

void main() {
  setUpAll(() async {
    AzTheme.useGoogleFonts = false;
    await initializeDateFormatting('fr_FR');
  });

  test('un envoi débite le solde et ajoute l’opération', () async {
    final repo = BankRepository();
    final before = repo.balance;
    final tx = await repo.send(repo.contacts.first, 5000, 'Test');
    expect(repo.balance, before - 5000);
    expect(repo.transactions.first, same(tx));
  });

  test('un envoi supérieur au solde est refusé', () async {
    final repo = BankRepository();
    await expectLater(repo.send(repo.contacts.first, repo.balance + 1, null), throwsStateError);
  });

  test('un envoi débite la carte choisie, jamais une carte gelée', () async {
    final repo = BankRepository();
    final second = repo.cards[1];
    await repo.send(repo.contacts.first, 1000, null, cardId: second.id);
    expect(repo.cards[1].balance, second.balance - 1000);
    repo.updateCard(repo.cards[1].copyWith(frozen: true));
    await expectLater(
      repo.send(repo.contacts.first, 1000, null, cardId: second.id),
      throwsStateError,
    );
  });

  test('l’agent comprend les montants', () {
    expect(parseAmount('envoie 50 € à moussa'), 5000);
    expect(parseAmount('envoie 1 200,50'), 120050);
    expect(parseAmount('2k pour fatou'), 200000);
    expect(parseAmount('envoie à fatou'), isNull);
  });

  test('l’agent prépare les bonnes actions sans rien exécuter', () {
    final repo = BankRepository();
    final c = context(repo);
    expect(answer('J’ai perdu ma carte', c).card, isA<FreezeCard>());
    final send = answer('Envoie 50 € à Moussa', c).card! as TransferCard;
    expect((send.contact.firstName, send.amount), ('Moussa', 5000));
    expect(answer('Envoie 99 000 € à Moussa', c).card, isNull);
    expect(repo.cards.first.frozen, isFalse);
    expect(repo.balance, BankRepository().balance);
  });

  test('le titulaire est MMD.Dev', () {
    final repo = BankRepository();
    expect((repo.ownerName, repo.ownerEmail), ('MMD.Dev', 'mmddev310@gmail.com'));
    expect(repo.cards.map((c) => c.holder).toSet(), {'MMD.DEV'});
  });

  testWidgets('bienvenue puis accueil', (tester) async {
    final semantics = tester.ensureSemantics();
    await boot(tester, home: const OnboardingScreen());
    await tapLabel(tester, 'Commencer');
    await settle(tester, 25);
    expect(find.text('Solde total'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('onglet Envoyer : parcours complet jusqu’au succès', (tester) async {
    final semantics = tester.ensureSemantics();
    await boot(tester);
    await tapLabel(tester, 'Envoyer');
    expect(find.text('Moussa Diop'), findsOneWidget);
    await sendFlow(tester, ['1', '2', 'Virgule', '5']);
    expect(find.text('Argent envoyé'), findsOneWidget);
    expect(find.text(Fmt.money(1250)), findsWidgets);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('une carte ouvre le carrousel, qu’on fait défiler', (tester) async {
    final semantics = tester.ensureSemantics();
    await boot(tester);
    await tapLabel(tester, RegExp('Gérer Principale'));
    expect(find.text('1 / 5'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(PageView), const Offset(-240, 0));
      await settle(tester);
    }
    expect(find.text('4 / 5'), findsOneWidget);
    await tapText(tester, 'Détails');
    expect(find.text('254'), findsOneWidget);
    await tapText(tester, 'Geler');
    expect(find.text('Carte gelée'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('analyses : semaine puis mois', (tester) async {
    final semantics = tester.ensureSemantics();
    await boot(tester);
    await tapLabel(tester, 'Analyses');
    await tapText(tester, 'Mois');
    expect(find.text('Total'), findsOneWidget);
    await tapText(tester, 'Factures');
    await reveal(tester, find.text('EDF'));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('l’agent gèle la carte seulement après confirmation', (tester) async {
    final semantics = tester.ensureSemantics();
    await boot(tester);
    await tapLabel(tester, 'Réglages');
    await tapText(tester, 'Azura IA');
    await tapText(tester, 'Geler ma carte');
    await settle(tester, 30);
    expect(find.text('Geler maintenant'), findsOneWidget);
    await tapText(tester, 'Geler maintenant');
    expect(find.text('Réactiver la carte'), findsOneWidget);
    semantics.dispose();
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 740), 1.5),
    (const Size(1000, 800), 1.0),
  ]) {
    testWidgets(
      'aucun débordement en ${size.width.toInt()}x${size.height.toInt()}, texte x$scale',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await boot(tester, size: size, scale: scale, home: const OnboardingScreen());
        await tapLabel(tester, 'Commencer');
        await settle(tester, 25);

        Future<void> scrollThrough() async {
          for (var i = 0; i < 6; i++) {
            await tester.dragFrom(Offset(size.width / 2, size.height * 0.6), const Offset(0, -350));
            await settle(tester, 5);
          }
        }

        await scrollThrough();
        await tapLabel(tester, 'Analyses');
        await scrollThrough();
        await tapLabel(tester, 'Réglages');
        await scrollThrough();

        await tapText(tester, 'Mes cartes');
        await scrollThrough();
        await back(tester);
        await tapText(tester, 'Recevoir de l’argent');
        await tester.tapAt(const Offset(5, 5));
        await settle(tester);
        await tapText(tester, 'Historique');
        await back(tester);
        await tapText(tester, 'Azura IA');
        await tapText(tester, 'Analyse mes dépenses');
        await settle(tester, 40);
        await back(tester);

        await tapLabel(tester, 'Accueil');
        await tapLabel(tester, 'Notifications');
        await tester.tapAt(const Offset(5, 5));
        await settle(tester);
        await tapLabel(tester, 'Envoyer');
        await sendFlow(tester, ['1']);
        expect(find.text('Argent envoyé'), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );
  }
}
