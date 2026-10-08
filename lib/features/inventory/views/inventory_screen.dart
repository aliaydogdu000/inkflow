import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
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
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Container(
          height: 48,
          decoration: BoxDecoration(
            color: colors.onSurfaceAt(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.onSurfaceAt(0.1)),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            style: TextStyle(color: colors.onSurface),
            decoration: InputDecoration(
              hintText: l10n.searchInventory,
              hintStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
              prefixIcon: Icon(Icons.search, color: colors.onSurfaceAt(0.54)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ),
      body: BlocBuilder<InventoryBloc, InventoryState>(
        builder: (context, state) {
          if (state is InventoryLoading) {
            return Center(
              child: CircularProgressIndicator(color: colors.primary),
            );
          } else if (state is InventoryError) {
            debugPrint('InventoryError: ${state.message}');
            return Center(
              child: Text(
                state.message,
                style: TextStyle(color: colors.error),
              ),
            );
          } else if (state is InventoryLoaded) {
            final items = state.inventory;
            if (items.isEmpty) {
              return Center(
                child: Text(
                  l10n.noInksInInventory,
                  style: TextStyle(color: colors.onSurfaceAt(0.4)),
                ),
              );
            }

            return ListView.separated(
              // Bottom inset clears the FAB so the last card isn't hidden
              // behind it.
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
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
        backgroundColor: colors.primary,
        icon: Icon(Icons.add, color: colors.onPrimary),
        label: Text(
          l10n.addInk,
          style: TextStyle(color: colors.onPrimary, fontWeight: FontWeight.bold),
        ),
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
    final colors = Theme.of(context).colorScheme;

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

    Color hexColor = Colors.grey;
    if (item.hexColor != null && item.hexColor!.length >= 6) {
      try {
        hexColor = Color(int.parse(item.hexColor!.replaceAll('#', '0xFF')));
      } catch (_) {}
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onSurfaceAt(0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Color Indicator
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: hexColor,
              shape: BoxShape.circle,
              border: Border.all(color: colors.onSurfaceAt(0.24), width: 2),
            ),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "${item.brand ?? ''} - ${item.itemName}",
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (isExpired || isExpiringSoon)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isExpired
                              ? colors.error.withValues(alpha: 0.15)
                              : const Color(0xFFFFB74D).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isExpired
                                ? colors.error.withValues(alpha: 0.5)
                                : const Color(0xFFFFB74D).withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: isExpired ? colors.error : const Color(0xFFFFB74D),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isExpired ? l10n.inkExpiredBadge : l10n.inkExpiringBadge,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isExpired ? colors.error : const Color(0xFFFFB74D),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.numbers, size: 14, color: colors.onSurfaceAt(0.54)),
                    const SizedBox(width: 4),
                    // Esnek: lot numarası ve etiketi birlikte uzun ve sabit
                    // genişlikteyken dar telefonda satırı taşırıyordu.
                    // Kesilmiyor, kaydırılıyor: geri çağırmada aranan şey
                    // lot numarasının tamamı.
                    Expanded(
                      child: Text(
                        "${l10n.lotNumber}: ${item.lotNumber ?? l10n.notSpecified}",
                        style: TextStyle(color: colors.onSurfaceAt(0.7), fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.date_range, size: 14, color: colors.onSurfaceAt(0.54)),
                    const SizedBox(width: 4),
                    // Satır kaydırılıyor, kesilmiyor: dar ekranda "…" tam
                    // da asıl bilgi olan tarihi yutuyordu.
                    Expanded(
                      child: Text(
                        "${l10n.expirationDate}: ${item.expirationDate != null ? DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(item.expirationDate!) : l10n.notSpecified}",
                        style: TextStyle(
                          color: isExpired ? colors.error : colors.onSurfaceAt(0.7),
                          fontSize: 13,
                          fontWeight: isExpired ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Delete button
          IconButton(
            icon: Icon(Icons.delete_outline, color: colors.onSurfaceAt(0.54)),
            onPressed: () {
              if (item.id != null) {
                context.read<InventoryBloc>().add(DeleteInventoryItem(item.id!));
              }
            },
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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.onSurface),
              ),
              const SizedBox(height: 24),
              // Brand & Name
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandController,
                      style: TextStyle(color: colors.onSurface),
                      decoration: InputDecoration(
                        labelText: l10n.brand,
                        labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                        filled: true,
                        fillColor: colors.onSurfaceAt(0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      validator: (v) => v == null || v.isEmpty ? '*' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _nameController,
                      style: TextStyle(color: colors.onSurface),
                      decoration: InputDecoration(
                        labelText: l10n.itemName,
                        labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                        filled: true,
                        fillColor: colors.onSurfaceAt(0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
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
                      style: TextStyle(color: colors.onSurface),
                      decoration: InputDecoration(
                        labelText: l10n.lotNumber,
                        labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                        filled: true,
                        fillColor: colors.onSurfaceAt(0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      validator: (v) => v == null || v.isEmpty ? '*' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _hexController,
                      style: TextStyle(color: colors.onSurface),
                      decoration: InputDecoration(
                        labelText: l10n.hexColor,
                        labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                        filled: true,
                        fillColor: colors.onSurfaceAt(0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Expiration Date
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: colors.onSurfaceAt(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.date_range, color: colors.onSurfaceAt(0.54)),
                      const SizedBox(width: 12),
                      Text(
                        _selectedExpirationDate == null
                            ? l10n.expirationDate
                            : DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(_selectedExpirationDate!),
                        style: TextStyle(
                          color: _selectedExpirationDate == null ? colors.onSurfaceAt(0.5) : colors.onSurface,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel, style: TextStyle(color: colors.onSurfaceAt(0.7))),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _submit,
                      child: Text(l10n.save, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
