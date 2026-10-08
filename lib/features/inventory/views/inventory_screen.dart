import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/inventory_model.dart';
import '../bloc/inventory_bloc.dart';
import '../../finance/views/product_sale_sheet.dart';
import '../../../l10n/app_localizations.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

/// List filter above the inventory: by category, or everything running low.
enum _InventoryFilter { all, ink, supply, product, low }

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();
  _InventoryFilter _filter = _InventoryFilter.all;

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
            bool isLow(InventoryModel i) =>
                i.stockStatus == StockStatus.low ||
                i.stockStatus == StockStatus.out;
            final lowCount = state.inventory.where(isLow).length;
            final items = state.inventory.where((i) {
              switch (_filter) {
                case _InventoryFilter.all:
                  return true;
                case _InventoryFilter.ink:
                  return i.category == InventoryCategory.ink;
                case _InventoryFilter.supply:
                  return i.category == InventoryCategory.supply;
                case _InventoryFilter.product:
                  return i.category == InventoryCategory.product;
                case _InventoryFilter.low:
                  return isLow(i);
              }
            }).toList();

            Widget chip(_InventoryFilter f, String label) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );

            return Column(
              children: [
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    children: [
                      chip(_InventoryFilter.all, l10n.inventoryFilterAll),
                      chip(_InventoryFilter.ink, l10n.inventoryCategoryInk),
                      chip(_InventoryFilter.supply, l10n.inventoryCategorySupply),
                      chip(_InventoryFilter.product, l10n.inventoryCategoryProduct),
                      chip(_InventoryFilter.low, l10n.inventoryFilterLow(lowCount)),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Text(
                            l10n.noInksInInventory,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
                          ),
                        )
                      : ListView.separated(
                          // Bottom inset clears the FAB so the last card isn't
                          // hidden behind it.
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            return _InkCard(item: items[index]);
                          },
                        ),
                ),
              ],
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
            // Mürekkebin rengi: kayıtlı değilse boş bir karo. Sarf
            // malzemede renk yok, kutu ikonu.
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: item.category == InventoryCategory.ink
                    ? (swatch ?? appColors.tile)
                    : appColors.tile,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: appColors.line),
              ),
              child: switch (item.category) {
                InventoryCategory.supply => Icon(Icons.inventory_2_outlined,
                    size: 20, color: appColors.muted),
                InventoryCategory.product => Icon(Icons.shopping_bag_outlined,
                    size: 20, color: appColors.muted),
                InventoryCategory.ink => null,
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.itemName, style: textTheme.titleMedium),
                  if (item.brand != null && item.brand!.isNotEmpty)
                    Text(item.brand!, style: textTheme.bodySmall),
                  if (isExpired ||
                      isExpiringSoon ||
                      item.stockStatus == StockStatus.low ||
                      item.stockStatus == StockStatus.out) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isExpired || isExpiringSoon)
                          StatusPill(
                            label: isExpired ? l10n.inkExpiredBadge : l10n.inkExpiringBadge,
                            color: isExpired ? appColors.danger : appColors.warning,
                            icon: Icons.warning_amber_rounded,
                          ),
                        if (item.stockStatus == StockStatus.out)
                          StatusPill(
                            label: l10n.inventoryStockOut,
                            color: appColors.danger,
                          )
                        else if (item.stockStatus == StockStatus.low)
                          StatusPill(
                            label: l10n.inventoryStockLow,
                            color: appColors.warning,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  // Satırlar kaydırılıyor, kesilmiyor: geri çağırmada aranan
                  // şey lot numarasının ve tarihin tamamı. Sarf malzemede
                  // boşsa hiç gösterilmez.
                  if (item.category == InventoryCategory.ink ||
                      (item.lotNumber?.isNotEmpty ?? false)) ...[
                    _InkFact(
                      label: l10n.lotNumber,
                      value: (item.lotNumber?.isNotEmpty ?? false)
                          ? item.lotNumber!
                          : l10n.notSpecified,
                    ),
                    const SizedBox(height: 4),
                  ],
                  if (item.category == InventoryCategory.ink ||
                      item.expirationDate != null)
                    _InkFact(
                      label: l10n.expirationDate,
                      value: item.expirationDate != null
                          ? DateFormat.yMMMd(Localizations.localeOf(context).toString())
                              .format(item.expirationDate!)
                          : l10n.notSpecified,
                      valueColor: isExpired ? appColors.danger : null,
                    ),
                  if (item.category == InventoryCategory.product) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: item.salePrice == null
                              ? const SizedBox.shrink()
                              : _InkFact(
                                  label: l10n.inventorySalePrice,
                                  value: NumberFormat.currency(
                                    locale: Localizations.localeOf(context).toString(),
                                    symbol: '',
                                  ).format(item.salePrice).trim(),
                                ),
                        ),
                        TextButton.icon(
                          onPressed: () => showProductSaleSheet(context, product: item),
                          icon: const Icon(Icons.point_of_sale_outlined, size: 18),
                          label: Text(l10n.productSell),
                        ),
                      ],
                    ),
                  ],
                  if (item.quantity != null) ...[
                    // Lot/SKT satırları gösterildiyse araya boşluk; sarf
                    // malzemede üstteki 10'luk boşluk yeterli.
                    if (item.category == InventoryCategory.ink ||
                        (item.lotNumber?.isNotEmpty ?? false) ||
                        item.expirationDate != null)
                      const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _InkFact(
                            label: l10n.inventoryStock,
                            value: item.minQuantity == null
                                ? '${item.quantity}'
                                : '${item.quantity}  (${l10n.inventoryMinQuantity.toLowerCase()} ${item.minQuantity})',
                            valueColor: item.stockStatus == StockStatus.out
                                ? appColors.danger
                                : item.stockStatus == StockStatus.low
                                    ? appColors.warning
                                    : null,
                          ),
                        ),
                        _StepButton(
                          icon: Icons.remove,
                          tooltip: l10n.inventoryDecrease,
                          onPressed: item.quantity! > 0
                              ? () => context
                                  .read<InventoryBloc>()
                                  .add(AdjustInventoryQuantity(item, -1))
                              : null,
                        ),
                        const SizedBox(width: 6),
                        _StepButton(
                          icon: Icons.add,
                          tooltip: l10n.inventoryIncrease,
                          onPressed: () => context
                              .read<InventoryBloc>()
                              .add(AdjustInventoryQuantity(item, 1)),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ],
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

/// Small outlined -/+ button for counting stock on the card.
class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _StepButton({required this.icon, required this.tooltip, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: 18,
        style: IconButton.styleFrom(
          side: BorderSide(color: appColors.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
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
  final _quantityController = TextEditingController();
  final _minQuantityController = TextEditingController();
  final _salePriceController = TextEditingController();
  InventoryCategory _category = InventoryCategory.ink;
  DateTime? _selectedExpirationDate;

  bool get _isInk => _category == InventoryCategory.ink;

  @override
  void dispose() {
    _brandController.dispose();
    _nameController.dispose();
    _lotController.dispose();
    _hexController.dispose();
    _quantityController.dispose();
    _minQuantityController.dispose();
    _salePriceController.dispose();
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
      // SKT yalnız mürekkepte zorunlu (REACH izlenebilirliği).
      if (_isInk && _selectedExpirationDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.validationExpirationDateRequired), backgroundColor: colors.error),
        );
        return;
      }

      final lot = _lotController.text.trim();
      final newInk = InventoryModel(
        category: _category,
        brand: _brandController.text.trim(),
        itemName: _nameController.text.trim(),
        lotNumber: lot.isEmpty ? null : lot,
        hexColor: _isInk ? _hexController.text.trim() : null,
        expirationDate: _selectedExpirationDate,
        quantity: int.tryParse(_quantityController.text.trim()),
        minQuantity: int.tryParse(_minQuantityController.text.trim()),
        salePrice: _category == InventoryCategory.product
            ? double.tryParse(
                _salePriceController.text.trim().replaceAll(',', '.'))
            : null,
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
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<InventoryCategory>(
                  segments: [
                    ButtonSegment(
                      value: InventoryCategory.ink,
                      label: Text(l10n.inventoryCategoryInk),
                    ),
                    ButtonSegment(
                      value: InventoryCategory.supply,
                      label: FittedBox(child: Text(l10n.inventoryCategorySupply)),
                    ),
                    ButtonSegment(
                      value: InventoryCategory.product,
                      label: FittedBox(child: Text(l10n.inventoryCategoryProduct)),
                    ),
                  ],
                  selected: {_category},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _category = s.first),
                ),
              ),
              const SizedBox(height: 20),
              // Brand & Name
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandController,
                      decoration: InputDecoration(
                        labelText: l10n.brand,
                      ),
                      validator: (v) =>
                          _isInk && (v == null || v.isEmpty) ? '*' : null,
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
                        labelText: _isInk
                            ? l10n.lotNumber
                            : '${l10n.lotNumber} (${l10n.photoOptional.toLowerCase()})',
                      ),
                      validator: (v) =>
                          _isInk && (v == null || v.isEmpty) ? '*' : null,
                    ),
                  ),
                  if (_isInk) ...[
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
                ],
              ),
              const SizedBox(height: 16),
              // Expiration Date
              PickerField(
                onTap: _pickDate,
                icon: Icons.date_range,
                placeholder: _isInk
                    ? l10n.expirationDate
                    : '${l10n.expirationDate} (${l10n.photoOptional.toLowerCase()})',
                value: _selectedExpirationDate == null
                    ? null
                    : DateFormat.yMMMd(Localizations.localeOf(context).toString())
                        .format(_selectedExpirationDate!),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l10n.inventoryQuantity),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _minQuantityController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l10n.inventoryMinQuantity),
                    ),
                  ),
                ],
              ),
              if (_category == InventoryCategory.product) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _salePriceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(labelText: l10n.inventorySalePrice),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                l10n.inventoryStockHint,
                style: Theme.of(context).textTheme.bodySmall,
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
