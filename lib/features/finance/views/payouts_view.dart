import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/pay_label.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/payout_model.dart';
import '../../../data/repositories/payout_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/payout_bloc.dart';

/// Hakediş: what each artist earned from the month's takings, what they have
/// been paid, and what the studio still owes them.
class PayoutsView extends StatefulWidget {
  /// Finance branch filter. Payouts stay studio-wide; with a branch each
  /// card adds what the artist took and earned there.
  final String? locationId;

  const PayoutsView({super.key, this.locationId});

  @override
  State<PayoutsView> createState() => _PayoutsViewState();
}

class _PayoutsViewState extends State<PayoutsView> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    context.read<PayoutBloc>().add(LoadPayouts(_month));
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  void _shiftMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
    context.read<PayoutBloc>().add(LoadPayouts(_month));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;
    final formatter = NumberFormat.currency(
      locale: currency.formatLocale,
      symbol: currency.symbol,
    );

    return BlocBuilder<PayoutBloc, PayoutState>(
      builder: (context, state) {
        if (state is PayoutLoading || state is PayoutInitial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is PayoutError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                state.message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: colors.error),
              ),
            ),
          );
        }
        final loaded = state as PayoutLoaded;

        return ListView(
          // Bottom padding clears the floating nav bar.
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: l10n.payoutsPreviousMonth,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shiftMonth(-1),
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
                  onPressed: _isCurrentMonth ? null : () => _shiftMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: StatCard(
                accent: appColors.warning,
                title: l10n.payoutsOutstanding,
                value: formatter.format(loaded.totalOutstanding),
              ),
            ),
            const SizedBox(height: 12),
            if (loaded.rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  l10n.payoutsEmpty,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: appColors.muted),
                ),
              )
            else
              for (final row in loaded.rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ArtistPayoutCard(
                    row: row,
                    locationId: widget.locationId,
                    formatter: formatter,
                    onPay: () => _openPaySheet(context, row, l10n),
                    onOpenHistory: () => _openHistory(context, row, formatter),
                  ),
                ),
            const SizedBox(height: 8),
            Text(
              l10n.payoutsFootnote,
              style: textTheme.bodySmall?.copyWith(color: appColors.muted),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openPaySheet(
    BuildContext context,
    PayoutRow row,
    AppLocalizations l10n,
  ) async {
    final bloc = context.read<PayoutBloc>();
    final payout = await showModalBottomSheet<PayoutModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RecordPayoutSheet(row: row, l10n: l10n),
    );
    if (payout == null) return;
    bloc.add(RecordPayout(payout: payout, month: _month));
  }

  Future<void> _openHistory(
    BuildContext context,
    PayoutRow row,
    NumberFormat formatter,
  ) async {
    final bloc = context.read<PayoutBloc>();
    final repository = context.read<PayoutRepository>();
    final deletedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PayoutHistorySheet(
        row: row,
        formatter: formatter,
        payouts: repository.fetchPayouts(row.artist.id!),
      ),
    );
    if (deletedId == null) return;
    bloc.add(DeletePayout(id: deletedId, month: _month));
  }
}

class _ArtistPayoutCard extends StatelessWidget {
  final PayoutRow row;
  final String? locationId;
  final NumberFormat formatter;
  final VoidCallback onPay;
  final VoidCallback onOpenHistory;

  const _ArtistPayoutCard({
    required this.row,
    this.locationId,
    required this.formatter,
    required this.onPay,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final e = row.earnings;
    final wholeMoney = NumberFormat.currency(
      locale: formatter.locale,
      symbol: formatter.currencySymbol,
      decimalDigits: 0,
    );

    Widget figure(String label, double value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(formatter.format(value), style: textTheme.titleSmall),
              ),
            ],
          ),
        );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenHistory,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The pill takes its own width up to 60% of the card; the name
              // gives way first. A long "Sabit ₺20.000 + %20" only
              // ellipsizes on a narrow phone.
              LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        row.artist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints:
                          BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
                      child: StatusPill(
                        label: payLabel(row.artist, l10n, wholeMoney),
                        color: appColors.muted,
                        outlined: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  figure(l10n.payoutsCollected, e.collected),
                  figure(l10n.payoutsEarned, e.earned),
                  figure(l10n.payoutsPaid, e.paid),
                ],
              ),
              if (e.salary > 0) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.payoutsSalaryIncluded(formatter.format(e.salary)),
                  style: textTheme.bodySmall,
                ),
              ],
              if (locationId != null) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.payoutsAtLocation(
                    formatter.format(row.byLocation[locationId]?.collected ?? 0),
                    formatter.format(row.byLocation[locationId]?.earned ?? 0),
                  ),
                  style: textTheme.bodySmall?.copyWith(color: appColors.info),
                ),
              ],
              const SizedBox(height: 12),
              Divider(height: 1, color: appColors.line),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.payoutsBalance, style: textTheme.bodySmall),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatter.format(e.balance),
                            style: textTheme.titleLarge?.copyWith(
                              color: e.balance > 0 ? appColors.warning : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(onPressed: onPay, child: Text(l10n.payoutsPay)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordPayoutSheet extends StatefulWidget {
  final PayoutRow row;
  final AppLocalizations l10n;

  const _RecordPayoutSheet({required this.row, required this.l10n});

  @override
  State<_RecordPayoutSheet> createState() => _RecordPayoutSheetState();
}

class _RecordPayoutSheetState extends State<_RecordPayoutSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Prefilled with what is owed: paying the full balance is the usual case.
    final balance = widget.row.earnings.balance;
    _amountController = TextEditingController(
      text: balance > 0 ? balance.toStringAsFixed(2).replaceAll('.', ',') : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Turkish keyboards give a decimal comma; see TakePaymentDialog.
  double? get _parsed =>
      double.tryParse(_amountController.text.trim().replaceAll(',', '.'));

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      PayoutModel(
        artistId: widget.row.artist.id!,
        amount: _parsed!,
        paidAt: DateTime.now(),
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        // Two fields and a button still overflow a small phone with the
        // keyboard up; scrollable from the start.
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.payoutsRecordTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.row.artist.name,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(labelText: l10n.amount),
                  validator: (value) {
                    final raw = value?.trim().replaceAll(',', '.') ?? '';
                    if (raw.isEmpty) return l10n.validationAmountRequired;
                    final parsed = double.tryParse(raw);
                    if (parsed == null || parsed <= 0) {
                      return l10n.validationAmountInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _noteController,
                  decoration: InputDecoration(labelText: l10n.payoutsNote),
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _submit, child: Text(l10n.save)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Past payouts for one artist. Pops with the id of a payout the owner chose
/// to delete, so the view can dispatch the delete and reload.
class _PayoutHistorySheet extends StatelessWidget {
  final PayoutRow row;
  final NumberFormat formatter;
  final Future<List<PayoutModel>> payouts;

  const _PayoutHistorySheet({
    required this.row,
    required this.formatter,
    required this.payouts,
  });

  Future<void> _confirmDelete(BuildContext context, PayoutModel payout) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.payoutsDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop(payout.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(row.artist.name, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              SectionLabel(l10n.payoutsHistory),
              const SizedBox(height: 8),
              Flexible(
                child: FutureBuilder<List<PayoutModel>>(
                  future: payouts,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        snapshot.error.toString(),
                        style: textTheme.bodyMedium
                            ?.copyWith(color: Theme.of(context).colorScheme.error),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final list = snapshot.data!;
                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          l10n.payoutsHistoryEmpty,
                          style: textTheme.bodyMedium
                              ?.copyWith(color: appColors.muted),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: list.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: appColors.line),
                      itemBuilder: (context, i) {
                        final p = list[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(formatter.format(p.amount)),
                          subtitle: Text(
                            [
                              if (p.paidAt != null)
                                DateFormat.yMMMd(locale).format(p.paidAt!),
                              if (p.note != null && p.note!.isNotEmpty) p.note!,
                            ].join(' · '),
                          ),
                          trailing: p.id == null
                              ? null
                              : IconButton(
                                  tooltip: l10n.delete,
                                  icon: Icon(Icons.delete_outline,
                                      color: appColors.faint, size: 20),
                                  onPressed: () => _confirmDelete(context, p),
                                ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
