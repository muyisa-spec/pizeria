import 'package:intl/intl.dart';

final _currency = NumberFormat.decimalPattern('fr_FR');
String cdf(int amount) => '${_currency.format(amount)} CDF';
