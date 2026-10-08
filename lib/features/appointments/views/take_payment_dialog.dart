import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/enums/payment_method.dart';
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

/// One "amount + method" row. A split payment is several of these.
class _PaymentLine {
  final TextEditingController amount = TextEditingController();
  PaymentMethod method;

  _PaymentLine(this.method);

  /// Turkish keyboards give a decimal comma, and every other money form in
  /// the app normalises it. Without this "1500,50" parsed as null and a 0.00
  /// payment was recorded with no warning at all.
  double? get parsed => double.tryParse(amount.text.trim().replaceAll(',', '.'));
}

class _TakePaymentDialogState extends State<TakePaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final List<_PaymentLine> _lines = [_PaymentLine(PaymentMethod.cash)];
  String _paymentType = 'full';

  @override
  void dispose() {
    for (final line in _lines) {
      line.amount.dispose();
    }
    super.dispose();
  }

  void _addLine() {
    final used = _lines.map((l) => l.method).toSet();
    final next = PaymentMethod.values.firstWhere(
      (m) => !used.contains(m),
      orElse: () => PaymentMethod.cash,
    );
    setState(() => _lines.add(_PaymentLine(next)));
  }

  void _removeLine(_PaymentLine line) {
    setState(() => _lines.remove(line));
    line.amount.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final now = DateTime.now();
      // Every part of a split payment gets the same timestamp, so they sort
      // together in the history and fall in the same day's totals.
      final payments = [
        for (final line in _lines)
          PaymentModel(
            appointmentId: widget.appointment.id,
            customerId: widget.appointment.customerId,
            amount: line.parsed!,
            paymentType: _paymentType,
            paymentMethod: line.method.dbValue,
            paymentDate: now,
          ),
      ];

      // Using the current month bounds to refresh the payments in FinanceScreen if needed
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      context.read<PaymentBloc>().add(AddPayment(
        payments: payments,
        currentStart: start,
        currentEnd: end,
      ));
      context.read<AnalyticsService>().paymentRecorded(type: _paymentType);

      Navigator.of(context).pop();
    }
  }

  String? _validateAmount(String? value, AppLocalizations l10n) {
    // Was `v.isEmpty ? '*' : null`, which let any text through: the parse
    // in _submit then silently produced 0.00.
    final raw = value?.trim().replaceAll(',', '.') ?? '';
    if (raw.isEmpty) return l10n.validationAmountRequired;
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed <= 0) return l10n.validationAmountInvalid;
    return null;
  }

  List<Widget> _buildLine(
    _PaymentLine line,
    int index,
    AppLocalizations l10n,
    AppCurrency currency,
  ) {
    return [
      if (index > 0) const SizedBox(height: 20),
      TextFormField(
        controller: line.amount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: l10n.amount,
          prefixIcon: Icon(currency.icon),
          suffixIcon: index == 0
              ? null
              : IconButton(
                  tooltip: l10n.paymentRemoveMethod,
                  icon: const Icon(Icons.close),
                  onPressed: () => _removeLine(line),
                ),
        ),
        validator: (value) => _validateAmount(value, l10n),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<PaymentMethod>(
        // Keyed by the line so removing a middle row does not hand its
        // selection to the row that slides up into its place.
        key: ObjectKey(line),
        initialValue: line.method,
        // Expanded so a long label ("Havale / EFT") ellipsizes inside the
        // field instead of pushing the arrow off the edge on a small phone.
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.paymentMethod),
        items: [
          for (final m in PaymentMethod.values)
            DropdownMenuItem(
              value: m,
              child: Text(m.localize(l10n), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (val) {
          if (val != null) setState(() => line.method = val);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;
    final formatter = NumberFormat.currency(
        locale: currency.formatLocale, symbol: currency.symbol);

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
                for (var i = 0; i < _lines.length; i++)
                  ..._buildLine(_lines[i], i, l10n, currency),
                if (_lines.length < PaymentMethod.values.length)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _addLine,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.paymentAddMethod),
                    ),
                  ),
                if (_lines.length > 1) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.paymentSplitTotal,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        formatter.format(_lines.fold<double>(
                            0, (sum, l) => sum + (l.parsed ?? 0))),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ],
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
