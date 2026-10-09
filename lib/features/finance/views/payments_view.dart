import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/enums/payment_method.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/payment_model.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/payment_bloc.dart';
import '../../settings/bloc/location_cubit.dart';
import 'day_closing_widgets.dart';
import 'product_sale_sheet.dart';
import '../../../l10n/app_localizations.dart';

/// The original Finance body (monthly revenue card + payment history list),
/// extracted unchanged when the Finance tab gained its Overview/Payments
/// split — FinanceScreen is now just the shell around this and the reports
/// overview.
class PaymentsView extends StatefulWidget {
  /// Branch to list; null = all branches.
  final String? locationId;

  const PaymentsView({super.key, this.locationId});

  @override
  State<PaymentsView> createState() => _PaymentsViewState();
}

class _PaymentsViewState extends State<PaymentsView> {
  @override
  void initState() {
    super.initState();
    // Load current month's payments
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    context.read<PaymentBloc>().add(LoadPayments(start, end));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;
    final formatter =
        NumberFormat.currency(locale: currency.formatLocale, symbol: currency.symbol);

    return BlocBuilder<PaymentBloc, PaymentState>(
      builder: (context, state) {
        if (state is PaymentLoading) {
          return const Center(child: CircularProgressIndicator());
        } else if (state is PaymentError) {
          return Center(
            child: Text(
              state.message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.error),
            ),
          );
        } else if (state is PaymentLoaded) {
          final loc = widget.locationId;
          final payments = loc == null
              ? state.payments
              : state.payments.where((p) => p.locationId == loc).toList();
          final total = loc == null
              ? state.totalRevenue
              : payments.fold<double>(0, (s, p) => s + p.amount);
          return Column(
            children: [
              // Diğer iki sekmeyle aynı özet kartı: her sekmede farklı boyda
              // bir kart vardı. Column içinde içerik kadar daralmasın diye
              // tam genişlik.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: StatCard(
                    accent: colors.secondary,
                    title: l10n.monthlyRevenue,
                    value: formatter.format(total),
                  ),
                ),
              ),
              if (payments.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _MethodBreakdown(
                    payments: payments,
                    formatter: formatter,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: DayClosingCard(
                  formatter: formatter,
                  locations: context.watch<LocationCubit>().state,
                  locationId: loc,
                ),
              ),
              const SizedBox(height: 20),
              // Payment History Title + over-the-counter sale
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
                child: Row(
                  children: [
                    // Scales down rather than overflowing next to the
                    // button on a narrow phone.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SectionLabel(l10n.paymentHistory),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showProductSaleSheet(context),
                      icon: const Icon(Icons.point_of_sale_outlined, size: 18),
                      label: Text(l10n.productSell),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              // Payment List
              Expanded(
                child: payments.isEmpty
                    ? Center(
                        child: Text(
                          l10n.financeNoPayments,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: payments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          return _PaymentCard(
                              payment: payments[index],
                              formatter: formatter);
                        },
                      ),
              ),
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

/// This month's takings split by how they were paid — what the owner counts
/// against the till, the card terminal's report and the bank statement.
class _MethodBreakdown extends StatelessWidget {
  final List<PaymentModel> payments;
  final NumberFormat formatter;

  const _MethodBreakdown({required this.payments, required this.formatter});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    final totals = {for (final m in PaymentMethod.values) m: 0.0};
    for (final p in payments) {
      final method = PaymentMethod.fromDbValue(p.paymentMethod);
      if (method != null) totals[method] = totals[method]! + p.amount;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(l10n.paymentByMethod),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final m in PaymentMethod.values)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(m.icon, size: 14, color: appColors.muted),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                m.localize(l10n),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Scales down rather than wrapping: three six-figure
                        // amounts side by side on a 320pt phone.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatter.format(totals[m]),
                            style: textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final PaymentModel payment;
  final NumberFormat formatter;

  const _PaymentCard({required this.payment, required this.formatter});

  Future<void> _confirmDelete(BuildContext context, AppLocalizations l10n) async {
    final bloc = context.read<PaymentBloc>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.paymentDeleteConfirm),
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
    if (confirmed != true) return;
    final now = DateTime.now();
    bloc.add(DeletePayment(
      id: payment.id!,
      currentStart: DateTime(now.year, now.month, 1),
      currentEnd: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
    ));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.paymentDeleted)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    final isDeposit = payment.paymentType == 'deposit';
    final typeText = isDeposit ? l10n.deposit : l10n.fullPayment;
    final method = PaymentMethod.fromDbValue(payment.paymentMethod);
    final methodText =
        method?.localize(l10n) ?? payment.paymentMethod ?? l10n.notSpecified;

    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 14, payment.id != null ? 4 : 14, 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: appColors.tile,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(method?.icon ?? Icons.payments_outlined, color: colors.onSurface, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(formatter.format(payment.amount), style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  // Wrap, not Row: tür rozeti ve yöntem etiketi dar
                  // telefonda yan yana sığmadığında alt alta geçiyor.
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (payment.isProductSale)
                        StatusPill(
                          label: payment.quantity != null && payment.quantity! > 1
                              ? '${payment.productName} ×${payment.quantity}'
                              : payment.productName!,
                          color: appColors.info,
                          icon: Icons.shopping_bag_outlined,
                        )
                      else
                        StatusPill(
                          label: typeText,
                          color: isDeposit ? appColors.warning : appColors.success,
                        ),
                      Text(methodText, style: textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
            if (payment.paymentDate != null)
              Text(
                DateFormat.MMMd(Localizations.localeOf(context).toString()).format(payment.paymentDate!),
                style: textTheme.bodySmall,
              ),
            if (payment.id != null)
              IconButton(
                tooltip: l10n.delete,
                icon: Icon(Icons.delete_outline, size: 20, color: appColors.faint),
                onPressed: () => _confirmDelete(context, l10n),
              ),
          ],
        ),
      ),
    );
  }
}
