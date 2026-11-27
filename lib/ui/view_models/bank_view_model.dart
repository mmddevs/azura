import 'package:flutter/foundation.dart';

import '../../data/repositories/bank_repository.dart';
import '../../domain/models/models.dart';

class BankViewModel extends ChangeNotifier {
  BankViewModel(this._repo);

  final BankRepository _repo;
  bool _hideBalance = false;
  bool _sending = false;

  bool get hideBalance => _hideBalance;
  bool get sending => _sending;

  DateTime get now => _repo.now;
  String get ownerName => _repo.ownerName;
  String get initials => _repo.ownerInitials;
  List<Upcoming> get upcoming => _repo.upcoming;
  String get ownerEmail => _repo.ownerEmail;
  String get iban => _repo.iban;
  int get balance => _repo.balance;
  BankCard get payingCard => _repo.payingCard;
  int get savings => _repo.savings;
  int get savingsGoal => _repo.savingsGoal;
  List<BankCard> get cards => _repo.cards;
  List<BankTransaction> get transactions => _repo.transactions;
  List<Contact> get contacts => _repo.contacts;

  BankCard card(String id) => _repo.cards.firstWhere((c) => c.id == id);

  Iterable<BankTransaction> get _thisMonth =>
      _repo.transactions.where((t) => t.date.year == now.year && t.date.month == now.month);

  /// Dépenses du mois par catégorie, de la plus grosse à la plus petite.
  List<MapEntry<TxCategory, int>> get spendingByCategory => _byCategory(_thisMonth);

  /// Les sept derniers jours, du plus ancien à aujourd'hui.
  List<DateTime> get week =>
      List.generate(7, (i) => DateTime(now.year, now.month, now.day - 6 + i));

  List<BankTransaction> transactionsOn(DateTime day) => [
    for (final t in _repo.transactions)
      if (t.date.year == day.year && t.date.month == day.month && t.date.day == day.day) t,
  ];

  /// Dépenses d'un jour par catégorie, de la plus grosse à la plus petite.
  List<MapEntry<TxCategory, int>> spendingOn(DateTime day) => _byCategory(transactionsOn(day));

  static List<MapEntry<TxCategory, int>> _byCategory(Iterable<BankTransaction> list) {
    final totals = <TxCategory, int>{};
    for (final t in list.where((t) => !t.isIncome)) {
      totals[t.category] = (totals[t.category] ?? 0) - t.amount;
    }
    return totals.entries.toList()..sort((a, b) => b.value - a.value);
  }

  void toggleBalance() {
    _hideBalance = !_hideBalance;
    notifyListeners();
  }

  void updateCard(BankCard card) {
    _repo.updateCard(card);
    notifyListeners();
  }

  Future<BankTransaction> send(Contact to, int amount, [String? note, String? cardId]) async {
    if (_sending) throw StateError('Un transfert est déjà en cours');
    _sending = true;
    notifyListeners();
    try {
      return await _repo.send(to, amount, note, cardId: cardId);
    } finally {
      _sending = false;
      notifyListeners();
    }
  }
}
