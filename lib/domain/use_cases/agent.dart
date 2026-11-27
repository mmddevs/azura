import '../models/models.dart';

/// Ce que l'agent propose en plus de sa phrase.
sealed class AgentCard {
  const AgentCard();
}

class SpendingCard extends AgentCard {
  const SpendingCard(this.entries, this.total);

  final List<MapEntry<TxCategory, int>> entries;
  final int total;
}

class FreezeCard extends AgentCard {
  const FreezeCard(this.cardId);

  final String cardId;
}

class TransferCard extends AgentCard {
  const TransferCard(this.contact, this.amount);

  final Contact contact;
  final int? amount;
}

class IbanCard extends AgentCard {
  const IbanCard(this.iban);

  final String iban;
}

class AgentReply {
  const AgentReply(this.text, [this.card]);

  final String text;
  final AgentCard? card;
}

/// Les données que l'agent a le droit de lire.
class AgentContext {
  const AgentContext({
    required this.balance,
    required this.cards,
    required this.contacts,
    required this.spending,
    required this.iban,
    required this.money,
  });

  final int balance;
  final List<BankCard> cards;
  final List<Contact> contacts;
  final List<MapEntry<TxCategory, int>> spending;
  final String iban;
  final String Function(int) money;
}

/// Montant en centimes lu dans « 50 », « 50,25 », « 1 200 » ou « 2k ».
int? parseAmount(String text) {
  final m = RegExp(
    r'(\d{1,3}(?:[ \u00A0\u202F.]\d{3})+|\d+)(?:[,.](\d{1,2})(?!\d))?\s*(k\b)?',
    caseSensitive: false,
  ).firstMatch(text);
  if (m == null) return null;
  final units = int.tryParse(m.group(1)!.replaceAll(RegExp(r'\D'), ''));
  if (units == null || units > 9999999) return null;
  final cents = units * 100 + int.parse((m.group(2) ?? '').padRight(2, '0'));
  return m.group(3) == null ? cents : cents * 1000;
}

/// Agent local à règles : il comprend quelques intentions et prépare des
/// actions. Il n'exécute rien sans un geste de confirmation.
AgentReply answer(String question, AgentContext c) {
  final q = question.toLowerCase();
  bool has(List<String> words) => words.any(q.contains);

  if (has(['perdu', 'vol', 'gel', 'bloqu'])) {
    final card = c.cards.firstWhere(
      (card) => q.contains(card.label.toLowerCase()),
      orElse: () => c.cards.first,
    );
    return AgentReply(
      card.frozen
          ? 'Votre carte « ${card.label} » est déjà gelée. Vous pouvez la réactiver ici.'
          : 'Je peux geler votre carte « ${card.label} » tout de suite. '
                'Aucun paiement ne passera tant qu’elle reste gelée.',
      FreezeCard(card.id),
    );
  }
  if (has(['dépens', 'depens', 'budget', 'analys'])) {
    if (c.spending.isEmpty) {
      return const AgentReply('Aucune dépense enregistrée ce mois-ci pour le moment.');
    }
    final total = c.spending.fold<int>(0, (s, e) => s + e.value);
    return AgentReply(
      'Vous avez dépensé ${c.money(total)} ce mois-ci. '
      '${c.spending.first.key.label} arrive en tête.',
      SpendingCard(c.spending.take(4).toList(), total),
    );
  }
  if (has(['envo', 'virement', 'transf', 'payer'])) {
    final contact = c.contacts.where((p) => q.contains(p.firstName.toLowerCase())).firstOrNull;
    if (contact == null) {
      return AgentReply(
        'À qui ? Écrivez par exemple « Envoie 50 € à ${c.contacts.first.firstName} ».',
      );
    }
    final amount = parseAmount(q);
    if (amount != null && amount > c.balance) {
      return AgentReply('Votre solde de ${c.money(c.balance)} ne suffit pas pour cet envoi.');
    }
    return AgentReply(
      amount == null
          ? 'Je prépare un envoi à ${contact.name}. Choisissez le montant.'
          : 'Envoi de ${c.money(amount)} à ${contact.name} prêt. Vérifiez puis confirmez.',
      TransferCard(contact, amount),
    );
  }
  if (has(['solde', 'combien', 'argent'])) {
    return AgentReply('Votre solde disponible est de ${c.money(c.balance)}.');
  }
  if (has(['plafond', 'limite'])) {
    final card = c.cards.first;
    return AgentReply(
      'Le plafond de « ${card.label} » est de ${c.money(card.monthlyLimit)}, '
      'dont ${c.money(card.spent)} utilisés. Réglez-le dans l’onglet Cartes.',
    );
  }
  if (has(['iban', 'recevoir', 'rib'])) {
    return AgentReply('Voici votre IBAN, à partager pour être payé.', IbanCard(c.iban));
  }
  if (has(['bonjour', 'salut', 'hello', 'salam'])) {
    return const AgentReply('Bonjour ! Dites-moi ce que vous voulez faire avec votre argent.');
  }
  return const AgentReply(
    'Je peux analyser vos dépenses, geler une carte, préparer un envoi, '
    'ou donner votre solde et votre IBAN.',
  );
}
