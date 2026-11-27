import 'package:intl/intl.dart';

abstract final class Fmt {
  static const currency = '€';

  static String _grouped(int value) {
    final digits = value.toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write('\u202F');
      out.write(digits[i]);
    }
    return out.toString();
  }

  /// Partie entière d'un montant en centimes : « 15 068 ».
  static String units(int cents) => '${cents < 0 ? '−' : ''}${_grouped(cents.abs() ~/ 100)}';

  /// Décimales et devise : « ,40 € ».
  static String decimals(int cents) =>
      ',${(cents.abs() % 100).toString().padLeft(2, '0')}\u00A0$currency';

  /// « 15 068,40 € »
  static String money(int cents) => '${units(cents)}${decimals(cents)}';

  /// Sans les centimes quand ils sont nuls : « 300 € ».
  static String short(int cents) =>
      cents % 100 == 0 ? '${units(cents)}\u00A0$currency' : money(cents);

  static String signed(int cents) => '${cents > 0 ? '+' : ''}${money(cents)}';

  static String weekday(DateTime d) => DateFormat.E('fr_FR').format(d).replaceAll('.', '');

  static String dayTitle(DateTime d) => DateFormat('d MMMM, EEEE', 'fr_FR').format(d);

  static String time(DateTime d) => DateFormat.Hm('fr_FR').format(d);

  static String day(DateTime d, DateTime now) {
    final diff = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff <= 0) return 'Aujourd’hui';
    if (diff == 1) return 'Hier';
    final s = DateFormat('EEEE d MMMM', 'fr_FR').format(d);
    return '${s[0].toUpperCase()}${s.substring(1)}';
  }
}
