import 'package:flutter/material.dart';

/// Une carte bancaire Azura (données fictives de démonstration).
/// Tous les montants de l'application sont en centimes d'euro.
@immutable
class BankCard {
  const BankCard({
    required this.id,
    required this.label,
    required this.tier,
    required this.number,
    required this.holder,
    required this.expiry,
    required this.cvv,
    required this.color,
    this.topColor = const Color(0xFFFFFFFF),
    this.visa = true,
    this.balance = 0,
    this.onLight = false,
    this.frozen = false,
    this.contactless = true,
    this.online = true,
    this.monthlyLimit = 200000,
    this.spent = 0,
  });

  final String id;
  final String label;
  final String tier;
  final String number;
  final String holder;
  final String expiry;
  final String cvv;

  /// Couleur unie du bloc inférieur de la carte.
  final Color color;

  /// Couleur du bloc supérieur, qui porte le solde.
  final Color topColor;

  /// Réseau : VISA, sinon les deux disques.
  final bool visa;

  /// Argent disponible sur la carte.
  final int balance;

  /// Vrai si la carte est claire (texte foncé).
  final bool onLight;
  final bool frozen;
  final bool contactless;
  final bool online;
  final int monthlyLimit;
  final int spent;

  String get last4 => number.substring(number.length - 4);

  BankCard copyWith({
    bool? frozen,
    bool? contactless,
    bool? online,
    int? monthlyLimit,
    int? spent,
    int? balance,
  }) => BankCard(
    id: id,
    label: label,
    tier: tier,
    number: number,
    holder: holder,
    expiry: expiry,
    cvv: cvv,
    color: color,
    topColor: topColor,
    visa: visa,
    balance: balance ?? this.balance,
    onLight: onLight,
    frozen: frozen ?? this.frozen,
    contactless: contactless ?? this.contactless,
    online: online ?? this.online,
    monthlyLimit: monthlyLimit ?? this.monthlyLimit,
    spent: spent ?? this.spent,
  );
}

enum TxCategory {
  food('Courses & repas', Icons.restaurant_rounded, Color(0xFFEF4745)),
  transport('Transport', Icons.directions_car_rounded, Color(0xFF17171A)),
  shopping('Achats', Icons.shopping_bag_rounded, Color(0xFFF58583)),
  bills('Factures', Icons.bolt_rounded, Color(0xFF77787F)),
  leisure('Loisirs', Icons.movie_rounded, Color(0xFFF9BCBB)),
  transfer('Transferts', Icons.swap_horiz_rounded, Color(0xFF45464D)),
  income('Revenus', Icons.south_west_rounded, Color(0xFF0F8A5F));

  const TxCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

@immutable
class BankTransaction {
  const BankTransaction({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    this.note,
  });

  final String id;
  final String title;
  final TxCategory category;

  /// En centimes d’euro. Négatif = dépense.
  final int amount;
  final DateTime date;
  final String? note;

  bool get isIncome => amount > 0;
}

@immutable
class Contact {
  const Contact(this.name, this.phone, this.color);

  final String name;
  final String phone;
  final Color color;

  String get firstName => name.split(' ').first;

  String get initials => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p.characters.first.toUpperCase())
      .join();
}

@immutable
class Upcoming {
  const Upcoming(this.title, this.icon, this.amount, this.date);

  final String title;
  final IconData icon;
  final int amount;
  final DateTime date;
}
