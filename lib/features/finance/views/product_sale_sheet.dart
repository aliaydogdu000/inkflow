import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/enums/payment_method.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/inventory_model.dart';
import '../../../data/models/payment_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../inventory/bloc/inventory_bloc.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../../settings/bloc/location_cubit.dart';
import '../bloc/payment_bloc.dart';

/// Opens the over-the-counter sale form. [product] preselects an item, as
/// when "Sell" is tapped on an inventory card.
Future<void> showProductSaleSheet(BuildContext context, {InventoryModel? product}) {
  final payments = context.read<PaymentBloc>();
  final inventory = context.read<InventoryBloc>();
  final studio = context.read<StudioBloc>();
  final locations = context.read<LocationCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: payments),
        BlocProvider.value(value: inventory),
        BlocProvider.value(value: studio),
        BlocProvider.value(value: locations),
      ],
      child: _ProductSaleSheet(initial: product),
    ),
  );
}

class _ProductSaleSheet extends StatefulWidget {
  final InventoryModel? initial;

  const _ProductSaleSheet({this.initial});

  @override
  State<_ProductSaleSheet> createState() => _ProductSaleSheetState();
}

class _ProductSaleSheetState extends State<_ProductSaleSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  InventoryModel? _product;
  bool _other = false;
  int _quantity = 1;
  PaymentMethod _method = PaymentMethod.cash;
  String? _locationId;

  @override
  void initState() {
    super.initState();
    final inv = context.read<InventoryBloc>().state;
    if (inv is! InventoryLoaded) {
      context.read<InventoryBloc>().add(const LoadInventory());
    }
    _select(widget.initial);
    final locations = context.read<LocationCubit>().state;
    if (locations.isMultiLocation) _locationId = locations.active.first.id;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  void _select(InventoryModel? p) {
    _product = p;
    final price = p?.salePrice;
    if (price != null) {
      _price.text = price == price.roundToDouble()
          ? price.toStringAsFixed(0)
          : price.toStringAsFixed(2).replaceAll('.', ',');
    }
  }

  /// Turkish keyboards give a decimal comma.
  double? get _unitPrice =>
      double.tryParse(_price.text.trim().replaceAll(',', '.'));

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Free text when "Other" was picked or there are no retail items yet.
    final product = _other ? null : _product;
    final name = product?.itemName ?? _name.text.trim();
    final now = DateTime.now();
    final payments = context.read<PaymentBloc>();
    payments.add(AddPayment(
          payments: [
            PaymentModel(
              amount: _unitPrice! * _quantity,
              paymentType: 'full',
              paymentMethod: _method.dbValue,
              paymentDate: now,
              productId: product?.id,
              productName: name,
              quantity: _quantity,
              locationId: _locationId,
            ),
          ],
          currentStart: DateTime(now.year, now.month, 1),
          currentEnd: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        ));
    // The stock change happens in the database (trigger); reload the
    // inventory once the sale is saved so the count is current.
    final inventory = context.read<InventoryBloc>();
    payments.stream
        .firstWhere((s) => s is PaymentLoaded || s is PaymentError)
        .then((_) => inventory.add(const LoadInventory()));
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.productSaleSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final studio = context.watch<StudioBloc>().state;
    final currency =
        studio is StudioLoaded ? studio.studio.currency : AppCurrency.tryLira;
    final money =
        NumberFormat.currency(locale: currency.formatLocale, symbol: currency.symbol);
    final inv = context.watch<InventoryBloc>().state;
    final products = inv is InventoryLoaded
        ? inv.inventory.where((i) => i.category == InventoryCategory.product).toList()
        : const <InventoryModel>[];
    // No retail items yet: typing the name is the only option.
    final other = _other || products.isEmpty;
    final total = (_unitPrice ?? 0) * _quantity;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.productSaleTitle,
                    style: textTheme.titleLarge, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                if (products.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: _other ? '' : _product?.id,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.productSaleProduct),
                    items: [
                      for (final p in products)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            p.quantity == null
                                ? p.itemName
                                : '${p.itemName} · ${l10n.productSaleInStock(p.quantity!)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      DropdownMenuItem(value: '', child: Text(l10n.productSaleOther)),
                    ],
                    validator: (v) => v == null ? '*' : null,
                    onChanged: (v) => setState(() {
                      _other = v == '';
                      if (!_other) _select(products.firstWhere((p) => p.id == v));
                    }),
                  ),
                if (other) ...[
                  if (products.isNotEmpty) const SizedBox(height: 14),
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l10n.productSaleName),
                    validator: (v) => (v == null || v.trim().isEmpty) ? '*' : null,
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _price,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(labelText: l10n.productSaleUnitPrice),
                        validator: (_) => (_unitPrice == null || _unitPrice! <= 0)
                            ? l10n.validationAmountInvalid
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.outlined(
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text('$_quantity',
                          textAlign: TextAlign.center, style: textTheme.titleMedium),
                    ),
                    IconButton.outlined(
                      onPressed: () => setState(() => _quantity++),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<PaymentMethod>(
                  initialValue: _method,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.paymentMethod),
                  items: [
                    for (final m in PaymentMethod.values)
                      DropdownMenuItem(value: m, child: Text(m.localize(l10n))),
                  ],
                  onChanged: (v) => setState(() => _method = v ?? _method),
                ),
                if (context.watch<LocationCubit>().state case final locations
                    when locations.isMultiLocation) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String?>(
                    initialValue: _locationId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.locationLabel),
                    items: [
                      for (final l in locations.active)
                        DropdownMenuItem<String?>(value: l.id, child: Text(l.name)),
                    ],
                    onChanged: (v) => setState(() => _locationId = v),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text(l10n.productSaleTotal, style: textTheme.titleSmall)),
                    Text(money.format(total), style: textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(onPressed: _save, child: Text(l10n.productSell)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
