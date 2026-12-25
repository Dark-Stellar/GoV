import 'package:intl/intl.dart';

enum Currency {
  bdt('BDT', '৳', 'Bangladeshi Taka'),
  usd('USD', '\$', 'US Dollar'),
  eur('EUR', '€', 'Euro'),
  gbp('GBP', '£', 'British Pound'),
  aed('AED', 'د.إ', 'UAE Dirham'),
  sar('SAR', 'ر.س', 'Saudi Riyal'),
  sgd('SGD', 'S\$', 'Singapore Dollar'),
  myr('MYR', 'RM', 'Malaysian Ringgit');

  const Currency(this.code, this.symbol, this.name);

  final String code;
  final String symbol;
  final String name;

  static Currency fromCode(String code) {
    return Currency.values.firstWhere(
      (c) => c.code == code,
      orElse: () => Currency.bdt,
    );
  }
}

enum NumberFormatStyle {
  bangladeshi('Lakh/Crore (1,25,000)'),
  standard('Standard (125,000)');

  const NumberFormatStyle(this.label);
  final String label;
}

extension CurrencyFormat on Currency {
  String format(double amount, {NumberFormatStyle style = NumberFormatStyle.bangladeshi}) {
    final formatter = NumberFormat.currency(
      locale: 'bn_BD',
      symbol: symbol,
      decimalDigits: 2,
    );

    if (style == NumberFormatStyle.standard) {
      return NumberFormat.currency(
        locale: 'en_US',
        symbol: symbol,
        decimalDigits: 2,
      ).format(amount);
    }

    return formatter.format(amount);
  }
}