import 'package:intl/intl.dart';

import '../../../core/enums/expense_category.dart';
import '../../../core/enums/payment_method.dart';
import '../../../data/models/artist_model.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/payout_model.dart';
import '../../../l10n/app_localizations.dart';

/// CSV dialect for the export. Excel reads a CSV with the separators of the
/// machine's locale: Turkish Excel expects `;` between fields and a decimal
/// comma, and opens a comma-separated file as one column of text.
class CsvDialect {
  final String separator;
  final String decimal;

  const CsvDialect._(this.separator, this.decimal);

  static const turkish = CsvDialect._(';', ',');
  static const english = CsvDialect._(',', '.');

  factory CsvDialect.forLocale(String languageCode) =>
      languageCode == 'tr' ? turkish : english;
}

/// Builds the Finance exports. Pure: no I/O, so the content is testable.
class FinanceCsv {
  final AppLocalizations l10n;
  final CsvDialect dialect;
  final DateFormat _date = DateFormat('yyyy-MM-dd');

  FinanceCsv(this.l10n, this.dialect);

  /// A byte order mark first: without it Excel on Windows decodes UTF-8 as
  /// the legacy code page and Turkish letters come out garbled.
  static const bom = '﻿';

  String _amount(double v) {
    final s = v.toStringAsFixed(2);
    return dialect.decimal == '.' ? s : s.replaceAll('.', dialect.decimal);
  }

  String _cell(Object? value) {
    final s = value?.toString() ?? '';
    final needsQuotes = s.contains(dialect.separator) ||
        s.contains('"') ||
        s.contains('\n') ||
        s.contains('\r');
    return needsQuotes ? '"${s.replaceAll('"', '""')}"' : s;
  }

  String _encode(List<List<Object?>> rows) =>
      bom + rows.map((r) => r.map(_cell).join(dialect.separator)).join('\r\n');

  /// A branch column only when some row has a branch: a studio without
  /// branches gets the same file as before.
  String payments(
    List<PaymentModel> payments,
    Map<String, String> customerNames, {
    Map<String, String> locationNames = const {},
  }) {
    final sorted = [...payments]
      ..sort((a, b) => (a.paymentDate ?? DateTime(0))
          .compareTo(b.paymentDate ?? DateTime(0)));
    final withBranch = payments.any((p) => p.locationId != null);
    return _encode([
      [
        l10n.exportColumnDate,
        l10n.exportColumnCustomer,
        l10n.amount,
        l10n.paymentType,
        l10n.paymentMethod,
        l10n.exportColumnProduct,
        if (withBranch) l10n.locationLabel,
      ],
      for (final p in sorted)
        [
          p.paymentDate == null ? '' : _date.format(p.paymentDate!),
          customerNames[p.customerId] ?? '',
          _amount(p.amount),
          p.paymentType == 'deposit' ? l10n.deposit : l10n.fullPayment,
          PaymentMethod.fromDbValue(p.paymentMethod)?.localize(l10n) ??
              p.paymentMethod ??
              '',
          p.isProductSale
              ? (p.quantity != null && p.quantity! > 1
                  ? '${p.productName} ×${p.quantity}'
                  : p.productName!)
              : '',
          if (withBranch) locationNames[p.locationId] ?? '',
        ],
    ]);
  }

  /// With branches, a branchless expense is labelled shared.
  String expenses(
    List<ExpenseModel> expenses, {
    Map<String, String> locationNames = const {},
  }) {
    final sorted = [...expenses]
      ..sort((a, b) => (a.expenseDate ?? DateTime(0))
          .compareTo(b.expenseDate ?? DateTime(0)));
    final withBranch = expenses.any((e) => e.locationId != null);
    return _encode([
      [
        l10n.exportColumnDate,
        l10n.expenseCategory,
        l10n.amount,
        l10n.exportColumnDescription,
        if (withBranch) l10n.locationLabel,
      ],
      for (final e in sorted)
        [
          e.expenseDate == null ? '' : _date.format(e.expenseDate!),
          e.category.localize(l10n),
          _amount(e.amount),
          e.description ?? '',
          if (withBranch)
            e.locationId == null
                ? l10n.expenseLocationShared
                : locationNames[e.locationId] ?? '',
        ],
    ]);
  }

  /// One row per artist for the month: what was collected on their work,
  /// their share, what they were paid, and the all-time outstanding balance.
  String payouts(List<ArtistEarnings> earnings, List<ArtistModel> artists) {
    final byId = {for (final a in artists) a.id: a};
    return _encode([
      [
        l10n.exportColumnArtist,
        l10n.exportColumnRate,
        l10n.payoutsCollected,
        l10n.exportColumnSalary,
        l10n.payoutsEarned,
        l10n.payoutsPaid,
        l10n.payoutsBalance,
      ],
      for (final e in earnings)
        [
          byId[e.artistId]?.name ?? e.artistId,
          byId[e.artistId]?.commissionRate.toStringAsFixed(0) ?? '',
          _amount(e.collected),
          _amount(e.salary),
          _amount(e.earned),
          _amount(e.paid),
          _amount(e.balance),
        ],
    ]);
  }
}
