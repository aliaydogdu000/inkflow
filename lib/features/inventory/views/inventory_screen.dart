import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/inventory_model.dart';
import '../bloc/inventory_bloc.dart';
import '../../../l10n/app_localizations.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<InventoryBloc>().add(const LoadInventory());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    context.read<InventoryBloc>().add(LoadInventory(query: query));
  }

  void _showAddInkModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<InventoryBloc>(),
        child: const _AddInkForm(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: SizedBox(
          height: 46,
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: l10n.searchInventory,
              prefixIcon: const Icon(Icons.search),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ),
      body: BlocBuilder<InventoryBloc, InventoryState>(
        builder: (context, state) {
          if (state is InventoryLoading) {
            return Center(
              child: CircularProgressIndicator(),
            );
          } else if (state is InventoryError) {
            debugPrint('InventoryError: ${state.message}');
            return Center(
              child: Text(
                state.message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.error),
              ),
            );
          } else if (state is InventoryLoaded) {
            final items = state.inventory;
            if (items.isEmpty) {
              return Center(
                child: Text(
                  l10n.noInksInInventory,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
                ),
              );
            }

            return ListView.separated(
              // Bottom inset clears the FAB so the last card isn't hidden
              // behind it.
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                return _InkCard(item: items[index]);
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'inventory_fab',
        onPressed: _showAddInkModal,
        icon: const Icon(Icons.add),
        label: Text(l10n.addInk),
      ),
    );
  }
}

class _InkCard extends StatelessWidget {
  final InventoryModel item;

  const _InkCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    // Determine expiration status
    bool isExpired = false;
    bool isExpiringSoon = false;

    if (item.expirationDate != null) {
      final now = DateTime.now();
      final diff = item.expirationDate!.difference(now).inDays;
      if (diff < 0) {
        isExpired = true;
      } else if (diff <= 30) {
        isExpiringSoon = true;
      }
    }

    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    Color? swatch;
    if (item.hexColor != null && item.hexColor!.length >= 6) {
      try {
        swatch = Color(int.parse(item.hexColor!.replaceAll('#', '0xFF')));
      } catch (_) {}
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mürekkebin rengi: kayıtlı değilse boş bir karo.
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: swatch ?? appColors.tile,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: appColors.line),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.itemName, style: textTheme.titleMedium),
                  if (item.brand != null && item.brand!.isNotEmpty)
                    Text(item.brand!, style: textTheme.bodySmall),
                  if (isExpired || isExpiringSoon) ...[
                    const SizedBox(height: 8),
                    StatusPill(
                      label: isExpired ? l10n.inkExpiredBadge : l10n.inkExpiringBadge,
                      color: isExpired ? appColors.danger : appColors.warning,
                      icon: Icons.warning_amber_rounded,
                    ),
                  ],
                  const SizedBox(height: 10),
                  // Satırlar kaydırılıyor, kesilmiyor: geri çağırmada aranan
                  // şey lot numarasının ve tarihin tamamı.
                  _InkFact(
                    label: l10n.lotNumber,
                    value: item.lotNumber ?? l10n.notSpecified,
                  ),
                  const SizedBox(height: 4),
                  _InkFact(
                    label: l10n.expirationDate,
                    value: item.expirationDate != null
                        ? DateFormat.yMMMd(Localizations.localeOf(context).toString())
                            .format(item.expirationDate!)
                        : l10n.notSpecified,
                    valueColor: isExpired ? appColors.danger : null,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, size: 20, color: appColors.faint),
              onPressed: () {
                if (item.id != null) {
                  context.read<InventoryBloc>().add(DeleteInventoryItem(item.id!));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// "Etiket   değer" line on an ink card. Wraps instead of truncating.
class _InkFact extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InkFact({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$label  ', style: textTheme.bodySmall),
          TextSpan(
            text: value,
            style: textTheme.bodySmall?.copyWith(
              color: valueColor ?? Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddInkForm extends StatefulWidget {
  const _AddInkForm();

  @override
  State<_AddInkForm> createState() => _AddInkFormState();
}

class _AddInkFormState extends State<_AddInkForm> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _nameController = TextEditingController();
  final _lotController = TextEditingController();
  final _hexController = TextEditingController(text: '#000000');
  DateTime? _selectedExpirationDate;

  @override
  void dispose() {
    _brandController.dispose();
    _nameController.dispose();
    _lotController.dispose();
    _hexController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    // No custom builder: showDatePicker inherits the ambient app theme
    // (AppTheme.light/dark) automatically, so it follows the user's
    // light/dark preference instead of being locked to one mode.
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        _selectedExpirationDate = picked;
      });
    }
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedExpirationDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.validationExpirationDateRequired), backgroundColor: colors.error),
        );
        return;
      }

      final newInk = InventoryModel(
        brand: _brandController.text.trim(),
        itemName: _nameController.text.trim(),
        lotNumber: _lotController.text.trim(),
        hexColor: _hexController.text.trim(),
        expirationDate: _selectedExpirationDate,
      );

      context.read<InventoryBloc>().add(AddInventoryItem(newInk));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + keyboardSpace),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.addInk,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              // Brand & Name
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandController,
                      decoration: InputDecoration(
                        labelText: l10n.brand,
                      ),
                      validator: (v) => v == null || v.isEmpty ? '*' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: l10n.itemName,
                      ),
                      validator: (v) => v == null || v.isEmpty ? '*' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // LOT & Hex Color
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _lotController,
                      decoration: InputDecoration(
                        labelText: l10n.lotNumber,
                      ),
                      validator: (v) => v == null || v.isEmpty ? '*' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _hexController,
                      decoration: InputDecoration(
                        labelText: l10n.hexColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Expiration Date
              PickerField(
                onTap: _pickDate,
                icon: Icons.date_range,
                placeholder: l10n.expirationDate,
                value: _selectedExpirationDate == null
                    ? null
                    : DateFormat.yMMMd(Localizations.localeOf(context).toString())
                        .format(_selectedExpirationDate!),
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
    );
  }
}
