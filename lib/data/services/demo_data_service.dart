import 'package:flutter/material.dart';

import '../../domain/models/models.dart';

/// Source de données locale et fictive, en centimes d'euro.
/// À remplacer par une API réelle.
class DemoDataService {
  const DemoDataService();

  String get ownerName => 'MMD.Dev';
  String get ownerInitials => 'MD';
  String get ownerEmail => 'mmddev310@gmail.com';
  String get iban => 'FR76 3000 4000 0312 3456 7890 143';
  int get savings => 650000;
  int get savingsGoal => 1000000;

  List<BankCard> cards() => const [
    BankCard(
      id: 'c1',
      label: 'Principale',
      tier: 'Platine',
      number: '4539 7781 2046 9015',
      holder: 'MMD.DEV',
      expiry: '08/29',
      cvv: '412',
      color: Color(0xFFEF4745),
      topColor: Color(0xFFFFFFFF),
      visa: true,
      balance: 842040,
      spent: 123840,
      monthlyLimit: 300000,
    ),
    BankCard(
      id: 'c2',
      label: 'Voyage',
      tier: 'Premium',
      number: '4716 0932 5588 3270',
      holder: 'MMD.DEV',
      expiry: '03/28',
      cvv: '087',
      color: Color(0xFF17171A),
      topColor: Color(0xFFEF4745),
      visa: false,
      balance: 210000,
      spent: 41200,
      monthlyLimit: 450000,
    ),
    BankCard(
      id: 'c3',
      label: 'En ligne',
      tier: 'Virtuelle',
      number: '4024 0071 6630 1148',
      holder: 'MMD.DEV',
      expiry: '11/27',
      cvv: '936',
      color: Color(0xFF17171A),
      topColor: Color(0xFFFFFFFF),
      visa: true,
      balance: 64800,
      contactless: false,
      spent: 8990,
      monthlyLimit: 80000,
    ),
    BankCard(
      id: 'c4',
      label: 'Épargne',
      tier: 'Réserve',
      number: '4916 2207 9854 6632',
      holder: 'MMD.DEV',
      expiry: '06/30',
      cvv: '254',
      color: Color(0xFFEF4745),
      topColor: Color(0xFF17171A),
      visa: false,
      balance: 320000,
      spent: 0,
      monthlyLimit: 100000,
    ),
    BankCard(
      id: 'c5',
      label: 'Professionnelle',
      tier: 'Studio',
      number: '4485 6310 4472 0589',
      holder: 'MMD.DEV',
      expiry: '01/29',
      cvv: '701',
      color: Color(0xFFFFFFFF),
      topColor: Color(0xFFEF4745),
      visa: true,
      onLight: true,
      balance: 70000,
      spent: 64300,
      monthlyLimit: 250000,
    ),
  ];

  /// Prélèvements à venir.
  List<Upcoming> upcoming(DateTime now) {
    Upcoming u(String title, IconData icon, int cents, int inDays) =>
        Upcoming(title, icon, cents, DateTime(now.year, now.month, now.day + inDays));
    return [
      u('Netflix', Icons.movie_rounded, 1349, 2),
      u('Loyer', Icons.home_work_rounded, 78000, 4),
      u('EDF', Icons.bolt_rounded, 6730, 9),
      u('Salle de sport', Icons.fitness_center_rounded, 2990, 12),
    ];
  }

  List<Contact> contacts() => const [
    Contact('Moussa Diop', '+33 6 12 41 08 33', Color(0xFF17171A)),
    Contact('Fatou Sarr', '+33 6 90 35 12 20', Color(0xFF17171A)),
    Contact('Ibrahima Fall', '+33 7 11 86 40 02', Color(0xFF17171A)),
    Contact('Mariama Ba', '+33 6 25 51 98 70', Color(0xFF17171A)),
    Contact('Cheikh Gueye', '+33 7 63 07 24 45', Color(0xFF17171A)),
    Contact('Aïssatou Sow', '+33 6 04 43 88 91', Color(0xFF17171A)),
  ];

  List<BankTransaction> transactions(DateTime now) {
    var i = 0;
    BankTransaction t(
      String title,
      TxCategory c,
      int cents,
      int daysAgo,
      int hour, [
      String? note,
    ]) => BankTransaction(
      id: 't${i++}',
      title: title,
      category: c,
      amount: cents,
      date: DateTime(now.year, now.month, now.day - daysAgo, hour, 14),
      note: note,
    );

    return [
      t('Carrefour City', TxCategory.food, -4280, 0, 11),
      t('Uber', TxCategory.transport, -1860, 0, 8),
      t('Boulangerie Paul', TxCategory.food, -940, 0, 7),
      t('Moussa Diop', TxCategory.transfer, 4500, 1, 19, 'Remboursement dîner'),
      t('Zara', TxCategory.shopping, -7995, 1, 16),
      t('Navigo', TxCategory.transport, -8640, 1, 9),
      t('EDF', TxCategory.bills, -6730, 2, 10, 'Électricité'),
      t('Le Petit Bistrot', TxCategory.food, -3650, 2, 13),
      t('Monoprix', TxCategory.food, -6215, 3, 18),
      t('Cinéma UGC', TxCategory.leisure, -2400, 3, 21),
      t('Salaire', TxCategory.income, 324000, 4, 9, 'Virement employeur'),
      t('Amazon', TxCategory.shopping, -5490, 4, 15),
      t('Fatou Sarr', TxCategory.transfer, -6000, 4, 20, 'Cadeau'),
      t('Spotify', TxCategory.leisure, -1099, 5, 8),
      t('Franprix', TxCategory.food, -2875, 5, 19),
      t('Free Fibre', TxCategory.bills, -2999, 6, 7, 'Internet'),
      t('TotalEnergies', TxCategory.transport, -5840, 6, 17),
      t('Fnac', TxCategory.shopping, -12900, 11, 12),
      t('Mission freelance', TxCategory.income, 65000, 19, 16),
    ];
  }
}
