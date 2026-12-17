import 'format.dart';

class AppCurrency {
  const AppCurrency({
    required this.code,
    required this.name,
    required this.symbol,
  });

  final String code;
  final String name;
  final String symbol;

  /// Short label used in front of an amount field.
  String get fieldLabel => symbol.length == 1 ? '$symbol ' : '$symbol  ';
}

/// Currencies someone keeping books in East Africa is likely to switch between.
/// The code is what we store. Amounts are not converted.
const kCurrencies = <AppCurrency>[
  AppCurrency(code: 'TZS', name: 'Tanzanian shilling', symbol: 'TZS'),
  AppCurrency(code: 'KES', name: 'Kenyan shilling', symbol: 'KSh'),
  AppCurrency(code: 'UGX', name: 'Ugandan shilling', symbol: 'USh'),
  AppCurrency(code: 'RWF', name: 'Rwandan franc', symbol: 'RF'),
  AppCurrency(code: 'BIF', name: 'Burundian franc', symbol: 'FBu'),
  AppCurrency(code: 'ZAR', name: 'South African rand', symbol: 'R'),
  AppCurrency(code: 'NGN', name: 'Nigerian naira', symbol: '₦'),
  AppCurrency(code: 'GHS', name: 'Ghanaian cedi', symbol: 'GH₵'),
  AppCurrency(code: 'USD', name: 'US dollar', symbol: '\$'),
  AppCurrency(code: 'EUR', name: 'Euro', symbol: '€'),
  AppCurrency(code: 'GBP', name: 'British pound', symbol: '£'),
  AppCurrency(code: 'CAD', name: 'Canadian dollar', symbol: 'C\$'),
  AppCurrency(code: 'AUD', name: 'Australian dollar', symbol: 'A\$'),
  AppCurrency(code: 'INR', name: 'Indian rupee', symbol: '₹'),
  AppCurrency(code: 'CNY', name: 'Chinese yuan', symbol: 'CN¥'),
  AppCurrency(code: 'JPY', name: 'Japanese yen', symbol: '¥'),
  AppCurrency(code: 'AED', name: 'UAE dirham', symbol: 'AED'),
  AppCurrency(code: 'SAR', name: 'Saudi riyal', symbol: 'SAR'),
  AppCurrency(code: 'CHF', name: 'Swiss franc', symbol: 'CHF'),
  AppCurrency(code: 'SEK', name: 'Swedish krona', symbol: 'kr'),
];

AppCurrency currencyFor(String code) {
  for (final currency in kCurrencies) {
    if (currency.code == code) return currency;
  }
  return kCurrencies.first;
}

String formatAmount(String code, int amount) {
  final currency = currencyFor(code);
  final number = formatMoney(amount.abs());
  final body = currency.symbol.length == 1
      ? '${currency.symbol}$number'
      : '${currency.symbol} $number';
  if (amount < 0) return '-$body';
  return body;
}

String formatSignedAmount(String code, int amount, {required bool income}) {
  final sign = income ? '+' : '-';
  return '$sign ${formatAmount(code, amount.abs())}';
}

String hiddenAmount(String code) => '${currencyFor(code).symbol} ••••••';
