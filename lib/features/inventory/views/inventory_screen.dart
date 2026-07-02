import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../data/models/inventory_model.dart';
import '../bloc/inventory_bloc.dart';
import '../../../l10n/app_localizations.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<InventoryBloc>().add(const LoadInventory());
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

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.inventory,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<InventoryBloc, InventoryState>(
        builder: (context, state) {
          if (state is InventoryLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFBB86FC)),
            );
          } else if (state is InventoryError) {
            debugPrint('InventoryError: ${state.message}');
            return Center(
              child: Text(
                state.message,
                style: const TextStyle(color: Color(0xFFCF6679)),
              ),
            );
          } else if (state is InventoryLoaded) {
            final items = state.inventory;
            if (items.isEmpty) {
              return Center(
                child: Text(
                  l10n.noAppointmentsToday, // using a fallback or create a specific empty message
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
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
        backgroundColor: const Color(0xFFBB86FC),
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          l10n.addInk,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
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
              border: Border.all(color: Colors.white24, width: 2),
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
                        style: const TextStyle(
                          color: Colors.white,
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
                              ? const Color(0xFFCF6679).withValues(alpha: 0.15)
                              : const Color(0xFFFFB74D).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isExpired 
                                ? const Color(0xFFCF6679).withValues(alpha: 0.5)
                                : const Color(0xFFFFB74D).withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: isExpired ? const Color(0xFFCF6679) : const Color(0xFFFFB74D),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isExpired ? 'Expired' : 'Expiring',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isExpired ? const Color(0xFFCF6679) : const Color(0xFFFFB74D),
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
                    const Icon(Icons.numbers, size: 14, color: Colors.white54),
                    const SizedBox(width: 4),
                    Text(
                      "${l10n.lotNumber}: ${item.lotNumber ?? l10n.notSpecified}",
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.date_range, size: 14, color: Colors.white54),
                    const SizedBox(width: 4),
                    Text(
                      "${l10n.expirationDate}: ${item.expirationDate != null ? DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(item.expirationDate!) : l10n.notSpecified}",
                      style: TextStyle(
                        color: isExpired ? const Color(0xFFCF6679) : Colors.white70, 
                        fontSize: 13,
                        fontWeight: isExpired ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Delete button
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white54),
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
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFBB86FC),
              surface: Color(0xFF1E1E1E),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedExpirationDate = picked;
      });
    }
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedExpirationDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.validationExpirationDateRequired), backgroundColor: const Color(0xFFCF6679)),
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
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 24),
              // Brand & Name
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: l10n.brand,
                        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      validator: (v) => v == null || v.isEmpty ? '*' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: l10n.itemName,
                        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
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
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: l10n.lotNumber,
                        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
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
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: l10n.hexColor,
                        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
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
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.date_range, color: Colors.white54),
                      const SizedBox(width: 12),
                      Text(
                        _selectedExpirationDate == null
                            ? l10n.expirationDate
                            : DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(_selectedExpirationDate!),
                        style: TextStyle(
                          color: _selectedExpirationDate == null ? Colors.white.withValues(alpha: 0.5) : Colors.white,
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
                      child: Text(l10n.cancel, style: const TextStyle(color: Colors.white70)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFBB86FC),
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
