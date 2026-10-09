import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/artist_repository.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../data/repositories/payout_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/bloc/location_cubit.dart';
import 'finance_csv.dart';

/// Finance → Export: pick a month, share payments, expenses or payouts as
/// CSV through the system share sheet (Mail, WhatsApp, Files…).
Future<void> showFinanceExportSheet(BuildContext context) {
  // Deactivated branches included: an old month still names them.
  final locationNames = {
    for (final l in context.read<LocationCubit>().state.all)
      if (l.id != null) l.id!: l.name,
  };
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: context.read<PaymentRepository>()),
        RepositoryProvider.value(value: context.read<ExpenseRepository>()),
        RepositoryProvider.value(value: context.read<PayoutRepository>()),
        RepositoryProvider.value(value: context.read<ArtistRepository>()),
        RepositoryProvider.value(value: context.read<CustomerRepository>()),
      ],
      child: _ExportSheet(locationNames: locationNames),
    ),
  );
}

enum _Export { payments, expenses, payouts }

class _ExportSheet extends StatefulWidget {
  final Map<String, String> locationNames;

  const _ExportSheet({required this.locationNames});

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  late DateTime _month;
  _Export? _busy;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  Future<String> _build(_Export kind, AppLocalizations l10n, String lang) async {
    final csv = FinanceCsv(l10n, CsvDialect.forLocale(lang));
    final start = _month;
    final nextMonth = DateTime(_month.year, _month.month + 1);
    // Payments and expenses take an inclusive end; payouts an exclusive one.
    final lastSecond = nextMonth.subtract(const Duration(seconds: 1));
    switch (kind) {
      case _Export.payments:
        final paymentsFuture =
            context.read<PaymentRepository>().fetchPayments(start, lastSecond);
        final customers = await context.read<CustomerRepository>().fetchCustomers();
        return csv.payments(
          await paymentsFuture,
          {for (final c in customers) if (c.id != null) c.id!: c.name},
          locationNames: widget.locationNames,
        );
      case _Export.expenses:
        return csv.expenses(
          await context.read<ExpenseRepository>().fetchExpenses(start, lastSecond),
          locationNames: widget.locationNames,
        );
      case _Export.payouts:
        final earningsFuture =
            context.read<PayoutRepository>().fetchEarnings(start, nextMonth);
        final artists = await context.read<ArtistRepository>().fetchArtists();
        return csv.payouts(await earningsFuture, artists);
    }
  }

  Future<void> _export(_Export kind, String label, Rect? origin) async {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = kind);
    try {
      final content = await _build(kind, l10n, lang);
      final month = DateFormat('yyyy-MM').format(_month);
      final slug = switch (kind) {
        _Export.payments => 'payments',
        _Export.expenses => 'expenses',
        _Export.payouts => 'payouts',
      };
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(utf8.encode(content), mimeType: 'text/csv'),
        ],
        fileNameOverrides: ['inkflow-$slug-$month.csv'],
        subject: '$label — ${DateFormat.yMMMM(lang).format(_month)}',
        sharePositionOrigin: origin,
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed('$e'))));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final appColors = AppColors.of(context);
    final locale = Localizations.localeOf(context).toString();

    Widget tile(_Export kind, IconData icon, String label) => Builder(
          builder: (tileContext) => ListTile(
            leading: Icon(icon),
            title: Text(label),
            trailing: _busy == kind
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share, size: 20),
            onTap: _busy != null
                ? null
                : () {
                    // iPad anchors the share popover to the tapped row.
                    final box = tileContext.findRenderObject() as RenderBox?;
                    final origin = box == null
                        ? null
                        : box.localToGlobal(Offset.zero) & box.size;
                    _export(kind, label, origin);
                  },
          ),
        );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.exportTitle,
                style: textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              l10n.exportHint,
              style: textTheme.bodySmall?.copyWith(color: appColors.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: l10n.payoutsPreviousMonth,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(
                      () => _month = DateTime(_month.year, _month.month - 1)),
                ),
                Expanded(
                  child: Text(
                    DateFormat.yMMMM(locale).format(_month),
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: l10n.payoutsNextMonth,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _isCurrentMonth
                      ? null
                      : () => setState(() =>
                          _month = DateTime(_month.year, _month.month + 1)),
                ),
              ],
            ),
            tile(_Export.payments, Icons.receipt_long_outlined, l10n.exportPayments),
            tile(_Export.expenses, Icons.trending_down_rounded, l10n.exportExpenses),
            tile(_Export.payouts, Icons.handshake_outlined, l10n.exportPayouts),
          ],
        ),
      ),
    );
  }
}
