import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// How a customer paid.
///
/// `payments.payment_method` is a free varchar(50) with no check constraint,
/// so the `dbValue` strings are the contract. `credit_card` stays as it was
/// written before this enum existed; renaming it would orphan every payment
/// already recorded.
enum PaymentMethod {
  cash('cash', Icons.payments_outlined),
  card('credit_card', Icons.credit_card),
  bankTransfer('bank_transfer', Icons.account_balance_outlined);

  const PaymentMethod(this.dbValue, this.icon);

  final String dbValue;
  final IconData icon;

  /// Null for payments recorded without a method, and for any value this
  /// version of the app does not know.
  static PaymentMethod? fromDbValue(String? value) {
    for (final m in values) {
      if (m.dbValue == value) return m;
    }
    return null;
  }
}

extension PaymentMethodL10n on PaymentMethod {
  String localize(AppLocalizations l10n) {
    switch (this) {
      case PaymentMethod.cash:
        return l10n.cash;
      case PaymentMethod.card:
        return l10n.creditCard;
      case PaymentMethod.bankTransfer:
        return l10n.bankTransfer;
    }
  }
}
