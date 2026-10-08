import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/location_model.dart';
import '../../../l10n/app_localizations.dart';
import '../bloc/location_cubit.dart';

/// Settings → Locations. Owner-only writes (RLS); branches are deactivated
/// rather than deleted so past appointments keep their branch.
class LocationsScreen extends StatefulWidget {
  const LocationsScreen({super.key});

  @override
  State<LocationsScreen> createState() => _LocationsScreenState();
}

class _LocationsScreenState extends State<LocationsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<LocationCubit>().load();
  }

  Future<void> _edit(LocationModel? existing) async {
    final cubit = context.read<LocationCubit>();
    final result = await showDialog<LocationModel>(
      context: context,
      builder: (_) => _LocationDialog(existing: existing),
    );
    if (result == null) return;
    existing == null ? cubit.add(result) : cubit.update(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.locationsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'locations_fab',
        onPressed: () => _edit(null),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(l10n.locationAdd),
      ),
      body: BlocBuilder<LocationCubit, LocationState>(
        builder: (context, state) {
          if (state.error != null && state.all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(state.error!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: Theme.of(context).colorScheme.error)),
              ),
            );
          }
          if (state.all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l10n.locationsEmpty,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(color: appColors.muted)),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: state.all.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final l = state.all[i];
              return Opacity(
                opacity: l.isActive ? 1 : 0.5,
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text(l.name),
                    subtitle: l.address == null ? null : Text(l.address!),
                    onTap: () => _edit(l),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!l.isActive)
                          StatusPill(
                              label: l10n.locationInactive,
                              color: appColors.muted,
                              outlined: true),
                        PopupMenuButton<bool>(
                          icon: Icon(Icons.more_vert, color: appColors.muted),
                          onSelected: (active) => context
                              .read<LocationCubit>()
                              .update(l.copyWith(isActive: active)),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: !l.isActive,
                              child: Text(l.isActive
                                  ? l10n.locationDeactivate
                                  : l10n.locationActivate),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LocationDialog extends StatefulWidget {
  final LocationModel? existing;

  const _LocationDialog({this.existing});

  @override
  State<_LocationDialog> createState() => _LocationDialogState();
}

class _LocationDialogState extends State<_LocationDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _address = TextEditingController(text: widget.existing?.address ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.existing == null ? l10n.locationAdd : l10n.locationEdit),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.locationName),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.locationNameRequired : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                decoration: InputDecoration(labelText: l10n.locationAddress),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(LocationModel(
              id: widget.existing?.id,
              name: _name.text.trim(),
              address: _address.text.trim(),
              isActive: widget.existing?.isActive ?? true,
            ));
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
