import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/enums/app_currency.dart';
import '../../../data/models/appointment_model.dart';
import '../../../data/models/payment_model.dart';
import '../../finance/bloc/payment_bloc.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/services/analytics_service.dart';

class TakePaymentDialog extends StatefulWidget {
  final AppointmentModel appointment;

  const TakePaymentDialog({super.key, required this.appointment});

  @override
  State<TakePaymentDialog> createState() => _TakePaymentDialogState();
}

class _TakePaymentDialogState extends State<TakePaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String _paymentType = 'full';
  String _paymentMethod = 'cash';

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      // Turkish keyboards give a decimal comma, and every other money form
      // in the app normalises it. Without this "1500,50" parsed as null and
      // a 0.00 payment was recorded with no warning at all.
      final normalized = _amountController.text.trim().replaceAll(',', '.');
      final amount = double.parse(normalized);
      
      final payment = PaymentModel(
        appointmentId: widget.appointment.id,
        customerId: widget.appointment.customerId,
        amount: amount,
        paymentType: _paymentType,
        paymentMethod: _paymentMethod,
        paymentDate: DateTime.now(),
      );

      // Using the current month bounds to refresh the payments in FinanceScreen if needed
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      context.read<PaymentBloc>().add(AddPayment(
        payment: payment,
        currentStart: start,
        currentEnd: end,
      ));
      context
          .read<AnalyticsService>()
          .paymentRecorded(type: payment.paymentType ?? 'full');

      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;

    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          // Dialog adds MediaQuery.viewInsets to its own padding, so the
          // keyboard roughly halves the height available here. Without a
          // scroll view the Save button is unreachable while typing the
          // amount — which is the only time this dialog is ever open.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.takePayment,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                // Amount
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.amount,
                    prefixIcon: Icon(currency.icon),
                  ),
                  // Was `v.isEmpty ? '*' : null`, which let any text through:
                  // the parse below then silently produced 0.00.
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
                const SizedBox(height: 16),
                // Payment Type
                DropdownButtonFormField<String>(
                  initialValue: _paymentType,
                  decoration: InputDecoration(
                    labelText: l10n.paymentType,
                  ),
                  items: [
                    DropdownMenuItem(value: 'full', child: Text(l10n.fullPayment)),
                    DropdownMenuItem(value: 'deposit', child: Text(l10n.deposit)),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _paymentType = val);
                  },
                ),
                const SizedBox(height: 16),
                // Payment Method
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: InputDecoration(
                    labelText: l10n.paymentMethod,
                  ),
                  items: [
                    DropdownMenuItem(value: 'cash', child: Text(l10n.cash)),
                    DropdownMenuItem(value: 'credit_card', child: Text(l10n.creditCard)),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _paymentMethod = val);
                  },
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
