import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/procedure.dart';
import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../data/models/inventory_model.dart';
import '../../../data/models/service_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../inventory/bloc/inventory_bloc.dart';
import '../bloc/service_bloc.dart';
import '../bloc/studio_bloc.dart';

/// Stüdyonun hizmet ve fiyat listesi.
///
/// Randevu formundaki seçiciyi ve ileride "hangi hizmet daha çok satıyor"
/// analizini besleyen tek kaynak burası.
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ServiceBloc>().add(const LoadServices());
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
      appBar: AppBar(title: Text(l10n.settingsServices)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, l10n, null),
        icon: const Icon(Icons.add),
        label: Text(l10n.serviceAdd),
      ),
      body: BlocBuilder<ServiceBloc, ServiceState>(
        builder: (context, state) {
          if (state is ServiceLoading || state is ServiceInitial) {
            return Center(
                child: CircularProgressIndicator());
          }
          if (state is ServiceError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(state.message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.error),
                    textAlign: TextAlign.center),
              ),
            );
          }
          final services = (state as ServiceLoaded).services;
          if (services.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l10n.servicesEmpty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted),
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: services.length,
            itemBuilder: (context, i) =>
                _serviceCard(context, services[i], l10n, colors, formatter),
          );
        },
      ),
    );
  }

  Widget _serviceCard(
    BuildContext context,
    ServiceModel service,
    AppLocalizations l10n,
    ColorScheme colors,
    NumberFormat formatter,
  ) {
    final subtitleParts = <String>[
      if (service.procedure != Procedure.tattoo) service.procedure.localize(l10n),
      if (service.price != null) formatter.format(service.price)
      else l10n.servicePriceVaries,
      if (service.durationMinutes != null)
        l10n.serviceDurationMinutes(service.durationMinutes!),
      if (service.supplies.isNotEmpty)
        l10n.serviceSuppliesCount(service.supplies.length),
    ];

    return Opacity(
      // Pasif hizmet silinmiş değil, yalnızca seçiciye düşmüyor; listede
      // soluk görünüyor ki durumu tek bakışta anlaşılsın.
      opacity: service.isActive ? 1 : 0.5,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.of(context).card,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.of(context).line),
        ),
        // ListTile paints its ink splash on the nearest Material ancestor,
        // which here is behind the Container's own background colour — so the
        // tap ripple was invisible and Flutter asserted on it. Same fix as the
        // other tappable cards in this project.
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            title: Text(service.name),
            subtitle: Text(subtitleParts.join(' · ')),
            onTap: () => _openEditor(context, l10n, service),
            trailing: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: AppColors.of(context).muted),
              onSelected: (value) {
                final bloc = context.read<ServiceBloc>();
                if (value == 'toggle') {
                  bloc.add(UpdateService(
                      service.copyWith(isActive: !service.isActive)));
                } else if (value == 'delete' && service.id != null) {
                  _confirmDelete(context, service, l10n);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(service.isActive
                      ? l10n.serviceDeactivate
                      : l10n.serviceActivate),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child:
                      Text(l10n.delete, style: TextStyle(color: colors.error)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, ServiceModel service, AppLocalizations l10n) async {
    final bloc = context.read<ServiceBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.serviceDeleteTitle),
        content: Text(l10n.serviceDeleteConfirm),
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
    if (confirmed == true && service.id != null) {
      bloc.add(DeleteService(service.id!));
    }
  }

  Future<void> _openEditor(
      BuildContext context, AppLocalizations l10n, ServiceModel? existing) async {
    final bloc = context.read<ServiceBloc>();
    final result = await showDialog<ServiceModel>(
      context: context,
      builder: (_) => _ServiceEditorDialog(existing: existing),
    );
    if (result == null) return;
    bloc.add(existing == null ? AddService(result) : UpdateService(result));
  }
}

class _ServiceEditorDialog extends StatefulWidget {
  final ServiceModel? existing;

  const _ServiceEditorDialog({this.existing});

  @override
  State<_ServiceEditorDialog> createState() => _ServiceEditorDialogState();
}

class _ServiceEditorDialogState extends State<_ServiceEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;
  late Procedure _procedure;

  /// Recipe being edited: inventory id → per-appointment quantity, in the
  /// order the lines were added.
  late final Map<String, int> _supplies;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _procedure = e?.procedure ?? Procedure.tattoo;
    _supplies = {for (final s in e?.supplies ?? const []) s.inventoryId: s.quantity};
    final inventory = context.read<InventoryBloc>();
    if (inventory.state is! InventoryLoaded) inventory.add(const LoadInventory());
    _nameController = TextEditingController(text: e?.name ?? '');
    _priceController = TextEditingController(
        text: e?.price != null ? e!.price!.toStringAsFixed(0) : '');
    _durationController = TextEditingController(
        text: e?.durationMinutes != null ? '${e!.durationMinutes}' : '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final priceRaw = _priceController.text.trim().replaceAll(',', '.');
    final durationRaw = _durationController.text.trim();

    Navigator.of(context).pop(
      ServiceModel(
        id: widget.existing?.id,
        studioId: widget.existing?.studioId,
        name: _nameController.text.trim(),
        // Boş bırakılırsa null: fiyat işe göre değişiyor demek, 0 demek değil.
        price: priceRaw.isEmpty ? null : double.tryParse(priceRaw),
        durationMinutes: durationRaw.isEmpty ? null : int.tryParse(durationRaw),
        isActive: widget.existing?.isActive ?? true,
        procedure: _procedure,
        supplies: [
          for (final e in _supplies.entries)
            ServiceSupply(inventoryId: e.key, quantity: e.value),
        ],
        createdAt: widget.existing?.createdAt,
      ),
    );
  }

  /// Supplies whose count is tracked: only those can be deducted.
  List<InventoryModel> _trackedSupplies() {
    final state = context.read<InventoryBloc>().state;
    if (state is! InventoryLoaded) return const [];
    return state.inventory
        .where((i) =>
            i.id != null &&
            i.category == InventoryCategory.supply &&
            i.quantity != null)
        .toList();
  }

  Future<void> _addSupply() async {
    final l10n = AppLocalizations.of(context)!;
    final options =
        _trackedSupplies().where((i) => !_supplies.containsKey(i.id)).toList();
    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.serviceSupplyAdd),
        children: [
          if (options.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text(l10n.serviceSuppliesNone),
            ),
          for (final i in options)
            ListTile(
              title: Text(i.itemName),
              subtitle: i.brand == null ? null : Text(i.brand!),
              onTap: () => Navigator.of(dialogContext).pop(i.id),
            ),
        ],
      ),
    );
    if (picked != null) setState(() => _supplies[picked] = 1);
  }

  Widget _suppliesSection(AppLocalizations l10n) {
    final textTheme = Theme.of(context).textTheme;
    final appColors = AppColors.of(context);
    final inventory = context.watch<InventoryBloc>().state;
    final names = {
      if (inventory is InventoryLoaded)
        for (final i in inventory.inventory)
          if (i.id != null) i.id!: i.itemName,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.serviceSupplies),
        const SizedBox(height: 4),
        Text(l10n.serviceSuppliesHint,
            style: textTheme.bodySmall?.copyWith(color: appColors.muted)),
        for (final e in _supplies.entries)
          Row(
            children: [
              Expanded(
                child: Text(
                  names[e.key] ?? '…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove, size: 18),
                // Below one removes the line.
                onPressed: () => setState(() {
                  if (e.value > 1) {
                    _supplies[e.key] = e.value - 1;
                  } else {
                    _supplies.remove(e.key);
                  }
                }),
              ),
              SizedBox(
                width: 28,
                child: Text('${e.value}',
                    textAlign: TextAlign.center, style: textTheme.titleSmall),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add, size: 18),
                onPressed: () => setState(() => _supplies[e.key] = e.value + 1),
              ),
            ],
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _addSupply,
            icon: const Icon(Icons.add, size: 18),
            label: Text(l10n.serviceSupplyAdd),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(widget.existing == null ? l10n.serviceAdd : l10n.serviceEdit),
      content: Form(
        key: _formKey,
        // AlertDialog does not scroll its content, and the first field is
        // autofocus — so the keyboard is up the moment this opens and a
        // 667pt phone overflows by ~73pt, hiding the duration field.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.serviceName),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.serviceNameRequired
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration:
                    InputDecoration(labelText: l10n.servicePriceOptional),
                validator: (value) {
                  final raw = value?.trim().replaceAll(',', '.') ?? '';
                  if (raw.isEmpty) return null;
                  final parsed = double.tryParse(raw);
                  if (parsed == null || parsed < 0) {
                    return l10n.validationAmountInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration:
                    InputDecoration(labelText: l10n.serviceDurationOptional),
              ),
              const SizedBox(height: 16),
              // Choosing this service on an appointment sets its procedure.
              SegmentedButton<Procedure>(
                segments: [
                  for (final p in Procedure.values)
                    ButtonSegment(
                      value: p,
                      label: FittedBox(child: Text(p.localize(l10n))),
                    ),
                ],
                selected: {_procedure},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _procedure = s.first),
              ),
              const SizedBox(height: 20),
              _suppliesSection(l10n),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}
