import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/appointment_model.dart';
import '../../inventory/bloc/inventory_bloc.dart';
import '../bloc/appointment_bloc.dart';
import '../../../l10n/app_localizations.dart';

class SelectInksSheet extends StatefulWidget {
  final AppointmentModel appointment;

  const SelectInksSheet({super.key, required this.appointment});

  @override
  State<SelectInksSheet> createState() => _SelectInksSheetState();
}

class _SelectInksSheetState extends State<SelectInksSheet> {
  final Set<String> _selectedInkIds = {};

  @override
  void initState() {
    super.initState();
    // Pre-populate with existing inks
    if (widget.appointment.inks != null) {
      for (final ink in widget.appointment.inks!) {
        if (ink.id != null) {
          _selectedInkIds.add(ink.id!);
        }
      }
    }
    // Load inventory
    context.read<InventoryBloc>().add(const LoadInventory());
  }

  void _submit() {
    context.read<AppointmentBloc>().add(
      LinkInksToAppointment(
        appointmentId: widget.appointment.id!,
        inventoryIds: _selectedInkIds.toList(),
        date: widget.appointment.appointmentDate,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      height: MediaQuery.of(context).size.height * 0.7,
      // Material(transparency) so CheckboxListTile ink splashes paint above
      // the DecoratedBox background instead of being hidden behind it.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.selectUsedInks,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: BlocBuilder<InventoryBloc, InventoryState>(
              builder: (context, state) {
                if (state is InventoryLoading) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFFBB86FC)));
                } else if (state is InventoryLoaded) {
                  final items = state.inventory;
                  if (items.isEmpty) {
                    return Center(child: Text("No inks found in inventory.", style: TextStyle(color: Colors.white.withValues(alpha: 0.5))));
                  }
                  
                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final ink = items[index];
                      final isSelected = _selectedInkIds.contains(ink.id);
                      
                      Color hexColor = Colors.grey;
                      if (ink.hexColor != null && ink.hexColor!.length >= 6) {
                        try {
                          hexColor = Color(int.parse(ink.hexColor!.replaceAll('#', '0xFF')));
                        } catch (_) {}
                      }

                      return CheckboxListTile(
                        value: isSelected,
                        activeColor: const Color(0xFFBB86FC),
                        checkColor: Colors.white,
                        title: Text("${ink.brand ?? ''} - ${ink.itemName}", style: const TextStyle(color: Colors.white)),
                        subtitle: Text("LOT: ${ink.lotNumber ?? ''}", style: const TextStyle(color: Colors.white54)),
                        secondary: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: hexColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white24),
                          ),
                        ),
                        onChanged: (val) {
                          setState(() {
                            if (val == true && ink.id != null) {
                              _selectedInkIds.add(ink.id!);
                            } else {
                              _selectedInkIds.remove(ink.id);
                            }
                          });
                        },
                      );
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFBB86FC),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _submit,
            child: Text(l10n.save, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
        ),
      ),
    );
  }
}
