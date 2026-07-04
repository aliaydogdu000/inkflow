import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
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
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.onSurface),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: BlocBuilder<InventoryBloc, InventoryState>(
              builder: (context, state) {
                if (state is InventoryLoading) {
                  return Center(child: CircularProgressIndicator(color: colors.primary));
                } else if (state is InventoryLoaded) {
                  final items = state.inventory;
                  if (items.isEmpty) {
                    return Center(child: Text(l10n.noInksInInventory, style: TextStyle(color: colors.onSurfaceAt(0.5))));
                  }

                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final ink = items[index];
                      final isSelected = _selectedInkIds.contains(ink.id);
                      // REACH: linking an expired ink to a session must warn
                      // loudly (see guideline §3.1) — badge + snackbar, but
                      // not a hard block (the artist may have a valid reason).
                      final isExpired = ink.expirationDate != null &&
                          ink.expirationDate!.isBefore(DateTime.now());

                      Color hexColor = Colors.grey;
                      if (ink.hexColor != null && ink.hexColor!.length >= 6) {
                        try {
                          hexColor = Color(int.parse(ink.hexColor!.replaceAll('#', '0xFF')));
                        } catch (_) {}
                      }

                      return CheckboxListTile(
                        value: isSelected,
                        activeColor: colors.primary,
                        checkColor: Colors.white,
                        title: Row(
                          children: [
                            Flexible(
                              child: Text("${ink.brand ?? ''} - ${ink.itemName}",
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: colors.onSurface)),
                            ),
                            if (isExpired) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colors.error.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: colors.error.withValues(alpha: 0.5)),
                                ),
                                child: Text(
                                  l10n.inkExpiredBadge,
                                  style: TextStyle(
                                    color: colors.error,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text("LOT: ${ink.lotNumber ?? ''}",
                            style: TextStyle(
                                color: isExpired
                                    ? colors.error.withValues(alpha: 0.8)
                                    : colors.onSurfaceAt(0.54))),
                        secondary: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: hexColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: isExpired
                                    ? colors.error
                                    : colors.onSurfaceAt(0.24)),
                          ),
                        ),
                        onChanged: (val) {
                          setState(() {
                            if (val == true && ink.id != null) {
                              _selectedInkIds.add(ink.id!);
                              if (isExpired) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.inkExpiredWarning),
                                      backgroundColor: colors.error,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                              }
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
              backgroundColor: colors.primary,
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
