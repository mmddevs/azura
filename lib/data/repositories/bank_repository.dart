import '../../domain/models/models.dart';
import '../services/demo_data_service.dart';

/// Source unique de vérité, en mémoire pour la démo.
class BankRepository {
  BankRepository({this._service = const DemoDataService(), DateTime? now})
    : now = now ?? DateTime.now() {
    _cards = _service.cards();
    _transactions = _service.transactions(this.now);
  }

  final DemoDataService _service;
  final DateTime now;
  late List<BankCard> _cards;
  late List<BankTransaction> _transactions;

  String get ownerName => _service.ownerName;
  String get ownerInitials => _service.ownerInitials;
  List<Upcoming> get upcoming => _service.upcoming(now);
  String get ownerEmail => _service.ownerEmail;
  String get iban => _service.iban;
  int get savings => _service.savings;
  int get savingsGoal => _service.savingsGoal;

  /// Somme des cartes.
  int get balance => _cards.fold(0, (s, c) => s + c.balance);
  List<BankCard> get cards => List.unmodifiable(_cards);
  List<BankTransaction> get transactions => List.unmodifiable(_transactions);
  List<Contact> get contacts => _service.contacts();

  void updateCard(BankCard card) {
    _cards = [for (final c in _cards) c.id == card.id ? card : c];
  }

  /// La carte proposée par défaut : la mieux pourvue parmi les actives.
  BankCard get payingCard {
    final active = _cards.where((c) => !c.frozen).toList();
    return (active.isEmpty ? _cards : active).reduce((a, b) => b.balance > a.balance ? b : a);
  }

  /// Débite une carte. Lève [StateError] si l'envoi est impossible.
  Future<BankTransaction> send(Contact to, int amount, String? note, {String? cardId}) async {
    // Latence simulée d'un appel réseau.
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    final card = cardId == null ? payingCard : _cards.firstWhere((c) => c.id == cardId);
    if (card.frozen) throw StateError('Cette carte est gelée');
    if (amount <= 0 || amount > card.balance) {
      throw StateError('Solde insuffisant sur cette carte');
    }
    final tx = BankTransaction(
      id: 'u${_transactions.length}',
      title: to.name,
      category: TxCategory.transfer,
      amount: -amount,
      date: DateTime.now(),
      note: note,
    );
    updateCard(card.copyWith(balance: card.balance - amount));
    _transactions = [tx, ..._transactions];
    return tx;
  }
}
