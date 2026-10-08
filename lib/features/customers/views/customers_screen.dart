import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/grouped_tile.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/utils/turkish_case.dart';
import '../../../data/models/customer_model.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/customer_bloc.dart';

enum CustomerSort { az, za, newestFirst, oldestFirst }

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _searchController = TextEditingController();
  CustomerSort _sort = CustomerSort.newestFirst;

  List<CustomerModel> _sorted(List<CustomerModel> customers, Locale locale) {
    final list = List.of(customers);
    switch (_sort) {
      case CustomerSort.az:
        // Turkish alphabet, not code-unit order: plain compareTo dumps Çağla,
        // Ömer, Şule and Ülkü at the end of the list.
        list.sort((a, b) => compareNamesForLocale(a.name, b.name, locale));
      case CustomerSort.za:
        list.sort((a, b) => compareNamesForLocale(b.name, a.name, locale));
      case CustomerSort.newestFirst:
        list.sort((a, b) => (b.createdAt ?? DateTime(0))
            .compareTo(a.createdAt ?? DateTime(0)));
      case CustomerSort.oldestFirst:
        list.sort((a, b) => (a.createdAt ?? DateTime(0))
            .compareTo(b.createdAt ?? DateTime(0)));
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    // Pre-fetch if not already loaded, but the main.dart handles initial load.
    // However, if we're on this screen, we can trigger a load just in case.
    // context.read<CustomerBloc>().add(const LoadCustomers());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    context.read<CustomerBloc>().add(LoadCustomers(query: query));
  }

  void _showAddCustomerModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<CustomerBloc>(),
        child: const _AddCustomerForm(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return BlocListener<CustomerBloc, CustomerState>(
      listener: (context, state) {
        if (state is CustomerError) {
          debugPrint('CustomerError: ${state.message}');
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: colors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent, // inherited from home
        appBar: AppBar(
          title: SizedBox(
            height: 46,
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: l10n.searchCustomers,
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          actions: [
            PopupMenuButton<CustomerSort>(
              tooltip: l10n.customersSort,
              icon: const Icon(Icons.sort_rounded),
              onSelected: (sort) => setState(() => _sort = sort),
              itemBuilder: (context) => [
                for (final (sort, label) in [
                  (CustomerSort.az, l10n.sortAZ),
                  (CustomerSort.za, l10n.sortZA),
                  (CustomerSort.newestFirst, l10n.sortNewestFirst),
                  (CustomerSort.oldestFirst, l10n.sortOldestFirst),
                ])
                  PopupMenuItem(
                    value: sort,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(label,
                              style: _sort == sort
                                  ? Theme.of(context).textTheme.titleSmall
                                  : null),
                        ),
                        if (_sort == sort)
                          const Icon(Icons.check_rounded, size: 18),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
        body: BlocBuilder<CustomerBloc, CustomerState>(
          builder: (context, state) {
            if (state is CustomerLoading) {
              return const Center(child: CircularProgressIndicator());
            } else if (state is CustomerLoaded) {
              final customers =
                  _sorted(state.customers, Localizations.localeOf(context));

              if (customers.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.people_outline, size: 48, color: AppColors.of(context).faint),
                      const SizedBox(height: 16),
                      Text(
                        l10n.noCustomersFound,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.of(context).muted),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                // Bottom inset clears the FAB so the last card isn't hidden
                // behind it.
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: customers.length,
                itemBuilder: (context, index) {
                  final customer = customers[index];
                  return _CustomerCard(
                    customer: customer,
                    first: index == 0,
                    last: index == customers.length - 1,
                  );
                },
              );
            }

            // Initial or Error
            return const SizedBox.shrink();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'customers_fab',
          onPressed: _showAddCustomerModal,
          icon: const Icon(Icons.add),
          label: Text(l10n.addCustomer),
        ),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  final CustomerModel customer;
  final bool first;
  final bool last;

  const _CustomerCard({
    required this.customer,
    required this.first,
    required this.last,
  });

  bool get _isNew => customer.viewedAt == null;

  /// Full customer detail: contact, notes (seeded from the booking request's
  /// description on approval) and the tattoo reference photo. First open
  /// stamps viewed_at, clearing the NEW badge on every device.
  void _showDetail(BuildContext context) {
    final bloc = context.read<CustomerBloc>();
    final repository = context.read<CustomerRepository>();
    if (_isNew && customer.id != null) {
      bloc.add(MarkCustomerViewed(customer.id!));
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext)!;
        final colors = Theme.of(sheetContext).colorScheme;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: ListView(
                shrinkWrap: true,
                children: [
                  SectionLabel(l10n.customerDetail),
                  const SizedBox(height: 14),
                  Text(
                    customer.name,
                    style: Theme.of(sheetContext).textTheme.headlineSmall,
                  ),
                  if (customer.phone != null || customer.email != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      [customer.phone, customer.email]
                          .where((e) => e != null && e.isNotEmpty)
                          .join(' • '),
                      style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(color: AppColors.of(sheetContext).muted),
                    ),
                  ],
                  _BalanceCard(customer: customer),
                  if (customer.notes != null &&
                      customer.notes!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.customerNotes,
                      style: Theme.of(sheetContext).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      customer.notes!,
                      style: Theme.of(sheetContext).textTheme.bodyMedium,
                    ),
                  ],
                  if (customer.photoPath != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.appointmentPhoto,
                      style: Theme.of(sheetContext).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<String>(
                      future: repository.getPhotoUrl(customer.photoPath!),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return Container(
                            height: 180,
                            decoration: BoxDecoration(
                              color: AppColors.of(context).tile,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        }
                        final url = snapshot.data!;
                        return GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                              backgroundColor: Colors.transparent,
                              insetPadding: const EdgeInsets.all(16),
                              child: InteractiveViewer(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  child:
                                      Image.network(url, fit: BoxFit.contain),
                                ),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            child: Image.network(
                              url,
                              height: 220,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 100,
                                alignment: Alignment.center,
                                child: Icon(Icons.broken_image_outlined,
                                    color: colors.onSurfaceAt(0.4)),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    // Phone first, email as fallback: one quiet line keeps the row compact;
    // the detail sheet shows both in full.
    final contact = [customer.phone, customer.email]
        .firstWhere((e) => e != null && e.isNotEmpty, orElse: () => null);

    return GroupedTile(
      first: first,
      last: last,
      onTap: () => _showDetail(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: appColors.tile,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                customer.name.isNotEmpty
                    ? toUpperCaseForLocale(
                        customer.name[0], Localizations.localeOf(context))
                    : '?',
                style: textTheme.titleSmall,
              ),
            ),
            const SizedBox(width: 12),
            // Ad ve iletişim satırı esnek + ellipsis: uzun bir isim ya da
            // e-posta dar bir telefonda satırı taşırmasın.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall,
                        ),
                      ),
                      if (_isNew) ...[
                        const SizedBox(width: 8),
                        StatusPill(label: l10n.customerNewBadge, color: colors.onSurface),
                      ],
                    ],
                  ),
                  if (contact != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      contact,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.customersAnonymizeDialogTitle,
              icon: Icon(Icons.delete_outline, size: 20, color: appColors.faint),
              onPressed: () => _confirmAnonymize(context, customer),
            ),
          ],
        ),
      ),
    );
  }

  /// GDPR/KVKK erasure requires an explicit, informed confirmation — this
  /// isn't a plain delete, it's a data-processing decision, so a one-tap
  /// trash icon isn't appropriate on its own.
  Future<void> _confirmAnonymize(
      BuildContext context, CustomerModel customer) async {
    if (customer.id == null) return;
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final bloc = context.read<CustomerBloc>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.customersAnonymizeDialogTitle),
        content: Text(l10n.customersAnonymizeDialogBody(customer.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.customersAnonymizeConfirm,
                style: TextStyle(color: colors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      bloc.add(AnonymizeCustomer(customer.id!));
    }
  }
}

class _AddCustomerForm extends StatefulWidget {
  const _AddCustomerForm();

  @override
  State<_AddCustomerForm> createState() => _AddCustomerFormState();
}

class _AddCustomerFormState extends State<_AddCustomerForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final newCustomer = CustomerModel(
        name: _nameController.text.trim(),
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      );

      context.read<CustomerBloc>().add(AddCustomer(newCustomer));

      final l10n = AppLocalizations.of(context)!;
      final colors = Theme.of(context).colorScheme;
      context.read<AnalyticsService>().customerCreated();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.customerAdded),
          backgroundColor: colors.primary,
        )
      );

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
      // Kaydırılabilir: klavye açıldığında kullanılabilir yükseklik neredeyse
      // yarıya iniyor ve kaydırmasız bir Column'da alt kısım — Kaydet düğmesi
      // dahil — erişilemez hale geliyordu. Randevu formuyla aynı düzeltme.
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Text(
              l10n.addCustomer,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            _buildTextField(
              colors: colors,
              controller: _nameController,
              label: l10n.name,
              icon: Icons.person_outline,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return l10n.validationNameRequired;
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildTextField(
              colors: colors,
              controller: _phoneController,
              label: l10n.phone,
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              colors: colors,
              controller: _emailController,
              label: l10n.email,
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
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

  Widget _buildTextField({
    required ColorScheme colors,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }
}

/// Bu müşterinin anlaşılan / ödenen / kalan durumu.
///
/// Randevu fiyatları ve ödemeler ayrı tablolarda olduğu için tek sorguda
/// gelmiyor; detay açıldığında bir kez çekiliyor. Hiç fiyat girilmemişse kart
/// hiç gösterilmiyor — sıfırlarla dolu bir kart kullanıcıya yanlış bir
/// "borçsuz" izlenimi verirdi.
class _BalanceCard extends StatelessWidget {
  final CustomerModel customer;

  const _BalanceCard({required this.customer});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final customerId = customer.id;
    if (customerId == null) return const SizedBox.shrink();

    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;
    final formatter = NumberFormat.currency(
      locale: currency.formatLocale,
      symbol: currency.symbol,
    );

    return FutureBuilder<({double agreed, double paid})>(
      future: context.read<CustomerRepository>().fetchBalance(customerId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final agreed = snapshot.data!.agreed;
        final paid = snapshot.data!.paid;
        if (agreed == 0 && paid == 0) return const SizedBox.shrink();

        final remaining = agreed - paid;
        final owes = remaining > 0;

        final appColors = AppColors.of(context);
        final tone = owes ? appColors.danger : appColors.success;
        return Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: appColors.tint(tone),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row(context, l10n.balanceTotalAgreed, formatter.format(agreed)),
              const SizedBox(height: 4),
              _row(context, l10n.balanceTotalPaid, formatter.format(paid)),
              const Divider(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      owes ? l10n.balanceDue : l10n.balanceSettled,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(color: tone),
                    ),
                  ),
                  if (owes) ...[
                    const SizedBox(width: 12),
                    Text(
                      formatter.format(remaining),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: tone),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Row(
      children: [
        // Etiket esnek, tutar değil: Türkçe etiketler uzun ("Toplam anlaşılan
        // tutar") ve ikisi de sabit genişlikteyken dar bir telefonda satır
        // taşıyordu. Kısaltılacak taraf her zaman etiket olmalı, tutar değil.
        Expanded(
          child: Text(label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted)),
        ),
        const SizedBox(width: 12),
        Text(value,
            style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
