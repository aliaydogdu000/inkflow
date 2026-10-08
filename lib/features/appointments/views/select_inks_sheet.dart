import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/appointment_model.dart';
import '../../../data/models/inventory_model.dart';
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
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      height: MediaQuery.of(context).size.height * 0.7,
      child: SafeArea(
        top: false,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.selectUsedInks,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: BlocBuilder<InventoryBloc, InventoryState>(
              builder: (context, state) {
                if (state is InventoryLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is InventoryLoaded) {
                  // Yalnız mürekkep: sarf malzemenin lot izlenebilirliği yok.
                  final items = state.inventory
                      .where((i) => i.category == InventoryCategory.ink)
                      .toList();
                  if (items.isEmpty) {
                    return Center(child: Text(l10n.noInksInInventory, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted)));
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

                      final appColors = AppColors.of(context);
                      Color? swatch;
                      if (ink.hexColor != null && ink.hexColor!.length >= 6) {
                        try {
                          swatch = Color(int.parse(ink.hexColor!.replaceAll('#', '0xFF')));
                        } catch (_) {}
                      }

                      return CheckboxListTile(
                        value: isSelected,
                        title: Row(
                          children: [
                            Flexible(
                              child: Text("${ink.brand ?? ''} - ${ink.itemName}",
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall),
                            ),
                            if (isExpired) ...[
                              const SizedBox(width: 8),
                              StatusPill(label: l10n.inkExpiredBadge, color: appColors.danger),
                            ],
                          ],
                        ),
                        subtitle: Text("LOT: ${ink.lotNumber ?? ''}",
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: isExpired ? appColors.danger : null)),
                        secondary: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: swatch ?? appColors.tile,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                                color: isExpired ? appColors.danger : appColors.line),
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
            onPressed: _submit,
            child: Text(l10n.save),
          ),
        ],
        ),
      ),
    );
  }
}
