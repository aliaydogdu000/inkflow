import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/enums/expense_category.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/expense_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/expense_bloc.dart';

/// Expense side of the Finance tab. Mirrors PaymentsView: a total card for the
/// current month above the list, so revenue and cost read the same way.
class ExpensesView extends StatefulWidget {
  const ExpensesView({super.key});

  @override
  State<ExpensesView> createState() => _ExpensesViewState();
}

class _ExpensesViewState extends State<ExpensesView> {
  late DateTime _start;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, 1);
    _end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    context.read<ExpenseBloc>().add(LoadExpenses(_start, _end));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;
    final formatter = NumberFormat.currency(
      locale: currency.formatLocale,
      symbol: currency.symbol,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddSheet(context, l10n),
        icon: const Icon(Icons.add),
        label: Text(l10n.addExpense),
      ),
      body: BlocBuilder<ExpenseBloc, ExpenseState>(
        builder: (context, state) {
          if (state is ExpenseLoading) {
            return Center(
              child: CircularProgressIndicator(color: colors.secondary),
            );
          }
          if (state is ExpenseError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  state.message,
                  style: TextStyle(color: colors.error),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (state is! ExpenseLoaded) {
            return const SizedBox.shrink();
          }

          return Column(
            children: [
              _TotalCard(
                label: l10n.expensesTotalThisMonth,
                value: formatter.format(state.totalExpenses),
                colors: colors,
              ),
              Expanded(
                child: state.expenses.isEmpty
                    ? Center(
                        child: Text(
                          l10n.expensesEmpty,
                          style: TextStyle(color: colors.onSurfaceAt(0.5)),
                        ),
                      )
                    : ListView.builder(
                        // Son kart FAB'ın arkasında kalmasın.
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: state.expenses.length,
                        itemBuilder: (context, i) => _expenseCard(
                          state.expenses[i],
                          l10n,
                          colors,
                          formatter,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _expenseCard(
    ExpenseModel expense,
    AppLocalizations l10n,
    ColorScheme colors,
    NumberFormat formatter,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onSurfaceAt(0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.error.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        expense.category.localize(l10n),
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (expense.expenseDate != null)
                      Text(
                        DateFormat('d MMM').format(expense.expenseDate!),
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceAt(0.5),
                        ),
                      ),
                  ],
                ),
                if (expense.description != null &&
                    expense.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    expense.description!,
                    style: TextStyle(fontSize: 14, color: colors.onSurface),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Text(
            '- ${formatter.format(expense.amount)}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: colors.error,
              fontSize: 15,
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: colors.onSurfaceAt(0.38),
              size: 20,
            ),
            onPressed: () => _confirmDelete(context, expense, l10n),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ExpenseModel expense,
    AppLocalizations l10n,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final bloc = context.read<ExpenseBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteExpenseTitle),
        content: Text(l10n.deleteExpenseConfirm),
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

    if (confirmed != true || expense.id == null) return;
    bloc.add(
      DeleteExpense(id: expense.id!, currentStart: _start, currentEnd: _end),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.expenseDeleted)));
  }

  Future<void> _openAddSheet(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final bloc = context.read<ExpenseBloc>();
    final analytics = context.read<AnalyticsService>();
    final messenger = ScaffoldMessenger.of(context);
    final added = await showModalBottomSheet<ExpenseModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddExpenseSheet(l10n: l10n),
    );

    if (added == null) return;
    bloc.add(
      AddExpense(expense: added, currentStart: _start, currentEnd: _end),
    );
    analytics.expenseRecorded(category: added.category.dbValue);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.expenseAdded)));
  }
}

class _TotalCard extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme colors;

  const _TotalCard({
    required this.label,
    required this.value,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.error.withValues(alpha: 0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: colors.onSurfaceAt(0.6)),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: colors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddExpenseSheet extends StatefulWidget {
  final AppLocalizations l10n;

  const _AddExpenseSheet({required this.l10n});

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.supplies;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Virgüllü giriş (Türkçe klavye varsayılanı) parse edilemiyordu.
    final normalized = _amountController.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(normalized);
    if (amount == null || amount <= 0) return;

    Navigator.of(context).pop(
      ExpenseModel(
        category: _category,
        amount: amount,
        description: _descriptionController.text,
        expenseDate: _date,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        // Klavye açıkken beş alan küçük ekranlarda taşıyordu; kaydırılabilir.
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addExpense,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: _category,
                  decoration: InputDecoration(labelText: l10n.expenseCategory),
                  items: ExpenseCategory.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.localize(l10n)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(labelText: l10n.expenseAmount),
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
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: l10n.expenseDescriptionOptional,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(DateTime.now().year - 3),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: l10n.expenseDate),
                    child: Text(DateFormat('d MMMM y').format(_date)),
                  ),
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
