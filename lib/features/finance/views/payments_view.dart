import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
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
          return Center(child: CircularProgressIndicator(color: colors.secondary));
        } else if (state is PaymentError) {
          return Center(
            child: Text(
              state.message,
              style: TextStyle(color: colors.error),
            ),
          );
        } else if (state is PaymentLoaded) {
          return Column(
            children: [
              const SizedBox(height: 16),
              // Monthly Revenue Dashboard Card
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.secondary.withValues(alpha: 0.15),
                      colors.secondary.withValues(alpha: 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.secondary.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    Text(
                      l10n.monthlyRevenue,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.onSurfaceAt(0.7),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      formatter.format(state.totalRevenue),
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: colors.onSurface,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              // Payment History Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.paymentHistory,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Payment List
              Expanded(
                child: state.payments.isEmpty
                    ? Center(
                        child: Text(
                          l10n.financeNoPayments,
                          style: TextStyle(color: colors.onSurfaceAt(0.4)),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: state.payments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onSurfaceAt(0.06)),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.payments_outlined, color: colors.secondary, size: 24),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatter.format(payment.amount),
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                // Wrap, not Row: tür rozeti sabit genişlikte ve yöntem
                // etiketi yanındayken dar telefonda satır taşıyordu.
                // Sığmadıklarında alt alta geçiyorlar.
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isDeposit
                            ? const Color(0xFFFFB74D).withValues(alpha: 0.15)
                            : colors.secondary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        typeText,
                        style: TextStyle(
                          color: isDeposit ? const Color(0xFFFFB74D) : colors.secondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      methodText,
                      style: TextStyle(color: colors.onSurfaceAt(0.54), fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Date
          if (payment.paymentDate != null)
            Text(
              DateFormat.MMMd(Localizations.localeOf(context).toString()).format(payment.paymentDate!),
              style: TextStyle(color: colors.onSurfaceAt(0.54), fontSize: 13),
            ),
        ],
      ),
    );
  }
}
