import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../data/models/payment_model.dart';
import '../bloc/payment_bloc.dart';
import '../../../l10n/app_localizations.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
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
    final formatter = NumberFormat.currency(locale: Localizations.localeOf(context).toString(), symbol: '₺');

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.finance,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<PaymentBloc, PaymentState>(
        builder: (context, state) {
          if (state is PaymentLoading) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF03DAC6)));
          } else if (state is PaymentError) {
            return Center(
              child: Text(
                state.message,
                style: const TextStyle(color: Color(0xFFCF6679)),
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
                        const Color(0xFF03DAC6).withValues(alpha: 0.15),
                        const Color(0xFF03DAC6).withValues(alpha: 0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFF03DAC6).withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        l10n.monthlyRevenue,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white.withValues(alpha: 0.7),
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        formatter.format(state.totalRevenue),
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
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
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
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
                            l10n.noAppointmentsToday, // using a fallback
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: state.payments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            return _PaymentCard(payment: state.payments[index]);
                          },
                        ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final PaymentModel payment;

  const _PaymentCard({required this.payment});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final formatter = NumberFormat.currency(locale: Localizations.localeOf(context).toString(), symbol: '₺');
    
    final isDeposit = payment.paymentType == 'deposit';
    final typeText = isDeposit ? l10n.deposit : l10n.fullPayment;
    final methodText = payment.paymentMethod == 'cash' ? l10n.cash : (payment.paymentMethod == 'credit_card' ? l10n.creditCard : payment.paymentMethod ?? l10n.notSpecified);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF03DAC6).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.payments_outlined, color: Color(0xFF03DAC6), size: 24),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatter.format(payment.amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isDeposit 
                            ? const Color(0xFFFFB74D).withValues(alpha: 0.15)
                            : const Color(0xFF03DAC6).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        typeText,
                        style: TextStyle(
                          color: isDeposit ? const Color(0xFFFFB74D) : const Color(0xFF03DAC6),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      methodText,
                      style: const TextStyle(color: Colors.white54, fontSize: 13),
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
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
        ],
      ),
    );
  }
}
