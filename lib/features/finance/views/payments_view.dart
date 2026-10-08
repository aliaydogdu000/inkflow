import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/payment_model.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/payment_bloc.dart';
import '../../../l10n/app_localizations.dart';

/// The original Finance body (monthly revenue card + payment history list),
/// extracted unchanged when the Finance tab gained its Overview/Payments
/// split — FinanceScreen is now just the shell around this and the reports
/// overview.
class PaymentsView extends StatefulWidget {
  const PaymentsView({super.key});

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
                    value: formatter.format(state.totalRevenue),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Payment History Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SectionLabel(l10n.paymentHistory),
                ),
              ),
              const SizedBox(height: 4),
              // Payment List
              Expanded(
                child: state.payments.isEmpty
                    ? Center(
                        child: Text(
                          l10n.financeNoPayments,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: state.payments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          return _PaymentCard(
                              payment: state.payments[index],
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

class _PaymentCard extends StatelessWidget {
  final PaymentModel payment;
  final NumberFormat formatter;

  const _PaymentCard({required this.payment, required this.formatter});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    final isDeposit = payment.paymentType == 'deposit';
    final typeText = isDeposit ? l10n.deposit : l10n.fullPayment;
    final methodText = payment.paymentMethod == 'cash' ? l10n.cash : (payment.paymentMethod == 'credit_card' ? l10n.creditCard : payment.paymentMethod ?? l10n.notSpecified);

    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: appColors.tile,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(Icons.payments_outlined, color: colors.onSurface, size: 20),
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
          ],
        ),
      ),
    );
  }
}
