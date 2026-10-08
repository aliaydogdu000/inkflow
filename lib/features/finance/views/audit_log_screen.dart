import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/enums/expense_category.dart';
import '../../../core/enums/payment_method.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/audit_entry_model.dart';
import '../../../data/repositories/audit_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../../staff/bloc/staff_bloc.dart';

/// "Ödeme silindi" and "₺1.500,00 · Nakit" for an audit row. Pure, so the
/// wording is testable without a database.
(String, String) describeAuditEntry(
  AuditEntry e,
  AppLocalizations l10n,
  NumberFormat money,
  String locale,
) {
  final what = switch (e.tableName) {
    'payments' => l10n.auditPayment,
    'expenses' => l10n.auditExpense,
    'artist_payouts' => l10n.auditPayout,
    'day_closings' => l10n.auditClosing,
    _ => e.tableName,
  };
  final verb = switch (e.action) {
    'insert' => l10n.auditInserted,
    'update' => l10n.auditUpdated,
    _ => l10n.auditDeleted,
  };

  String amount(Map<String, dynamic>? d) =>
      d?['amount'] == null ? '' : money.format((d!['amount'] as num).toDouble());
  String method(Map<String, dynamic>? d) =>
      PaymentMethod.fromDbValue(d?['payment_method'] as String?)?.localize(l10n) ??
      (d?['payment_method'] as String? ?? '');
  String change(String before, String after) =>
      before == after ? after : '$before → $after';

  final o = e.oldData;
  final n = e.newData;
  final d = e.data;
  final parts = <String>[];
  switch (e.tableName) {
    case 'payments':
      parts.add(e.action == 'update' ? change(amount(o), amount(n)) : amount(d));
      final m = e.action == 'update' ? change(method(o), method(n)) : method(d);
      if (m.isNotEmpty) parts.add(m);
    case 'expenses':
      parts.add(ExpenseCategory.fromDbValue(d['category'] as String?).localize(l10n));
      parts.add(e.action == 'update' ? change(amount(o), amount(n)) : amount(d));
    case 'artist_payouts':
      parts.add(amount(d));
      final note = d['note'] as String?;
      if (note != null && note.isNotEmpty) parts.add(note);
    case 'day_closings':
      final date = d['closing_date'] as String?;
      if (date != null) parts.add(DateFormat.yMMMd(locale).format(DateTime.parse(date)));
  }
  return ('$what $verb', parts.where((p) => p.isNotEmpty).join(' · '));
}

/// Finance → Activity log: every change to money records, newest first.
/// Owner-only (RLS); nothing here can be edited.
class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  late Future<List<AuditEntry>> _entries;

  @override
  void initState() {
    super.initState();
    _entries = context.read<AuditRepository>().fetchRecent();
  }

  Future<void> _refresh() async {
    final next = context.read<AuditRepository>().fetchRecent();
    setState(() => _entries = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();

    final studio = context.watch<StudioBloc>().state;
    final currency =
        studio is StudioLoaded ? studio.studio.currency : AppCurrency.tryLira;
    final money =
        NumberFormat.currency(locale: currency.formatLocale, symbol: currency.symbol);
    final staff = context.watch<StaffBloc>().state;
    final names = <String, String>{
      if (staff is StaffLoaded)
        for (final a in staff.artists)
          if (a.userId != null) a.userId!: a.name,
    };
    final when = DateFormat.yMMMd(locale).add_Hm();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.auditTitle)),
      body: FutureBuilder<List<AuditEntry>>(
        future: _entries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  snapshot.error.toString(),
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: entries.length + 1,
              separatorBuilder: (_, i) =>
                  i == 0 ? const SizedBox(height: 8) : Divider(height: 1, color: appColors.line),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.auditHint,
                          style: textTheme.bodySmall?.copyWith(color: appColors.muted)),
                      if (entries.isEmpty) ...[
                        const SizedBox(height: 32),
                        Center(
                          child: Text(l10n.auditEmpty,
                              style: textTheme.bodyMedium
                                  ?.copyWith(color: appColors.muted)),
                        ),
                      ],
                    ],
                  );
                }
                final e = entries[i - 1];
                final (title, detail) = describeAuditEntry(e, l10n, money, locale);
                final who = e.actor == null
                    ? l10n.auditSystem
                    : names[e.actor] ?? l10n.auditUnknownUser;
                final (icon, color) = switch (e.action) {
                  'insert' => (Icons.add_circle_outline, appColors.success),
                  'update' => (Icons.edit_outlined, appColors.warning),
                  _ => (Icons.delete_outline, appColors.danger),
                };
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon, color: color),
                  title: Text(title, style: textTheme.titleSmall),
                  subtitle: Text(
                    [if (detail.isNotEmpty) detail, '$who · ${when.format(e.createdAt)}']
                        .join('\n'),
                    style: textTheme.bodySmall,
                  ),
                  isThreeLine: detail.isNotEmpty,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
