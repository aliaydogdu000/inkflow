import 'package:flutter/material.dart';

/// Currencies the studio can bill in. Stored on `studios.currency` (DB
/// values are the enum names below — keep them in sync with the
/// `studios_currency_check` constraint).
enum AppCurrency {
  tryLira('TRY', '₺', 'tr_TR', Icons.currency_lira_rounded),
  usDollar('USD', '\$', 'en_US', Icons.attach_money_rounded),
  euro('EUR', '€', 'de_DE', Icons.euro_symbol_rounded);

  /// ISO 4217 code, also the value stored in the DB.
  final String code;
  final String symbol;

  /// Locale used for [NumberFormat.currency] grouping/decimal conventions.
  final String formatLocale;

  /// Icon shown wherever an amount input needs a currency-specific glyph
  /// (e.g. the Take Payment dialog).
  final IconData icon;

  const AppCurrency(this.code, this.symbol, this.formatLocale, this.icon);

  static AppCurrency fromCode(String? code) {
    return AppCurrency.values.firstWhere(
      (c) => c.code == code,
      orElse: () => AppCurrency.tryLira,
    );
  }
}
