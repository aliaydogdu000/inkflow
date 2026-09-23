import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_theme.dart';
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
                hintText: l10n.searchCustomers,
                hintStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                prefixIcon: Icon(Icons.search, color: colors.onSurfaceAt(0.54)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          actions: [
            PopupMenuButton<CustomerSort>(
              tooltip: l10n.customersSort,
              icon: Icon(Icons.sort_rounded, color: colors.onSurfaceAt(0.7)),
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
                              style: TextStyle(
                                color: _sort == sort
                                    ? colors.primary
                                    : colors.onSurface,
                                fontWeight: _sort == sort
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              )),
                        ),
                        if (_sort == sort)
                          Icon(Icons.check_rounded,
                              size: 18, color: colors.secondary),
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
              return Center(
                child: CircularProgressIndicator(color: colors.primary),
              );
            } else if (state is CustomerLoaded) {
              final customers =
                  _sorted(state.customers, Localizations.localeOf(context));

              if (customers.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.people_outline, size: 64, color: colors.onSurfaceAt(0.2)),
                      const SizedBox(height: 16),
                      Text(
                        l10n.noCustomersFound,
                        style: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 16),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                // Bottom inset clears the FAB so the last card isn't hidden
                // behind it.
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: customers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final customer = customers[index];
                  return _CustomerCard(customer: customer);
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
          backgroundColor: colors.primary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            l10n.addCustomer,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  final CustomerModel customer;

  const _CustomerCard({required this.customer});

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
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext)!;
        final colors = Theme.of(sheetContext).colorScheme;
        return Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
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
                  Text(
                    l10n.customerDetail,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _BalanceCard(customer: customer),
                  Text(
                    customer.name,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                  if (customer.phone != null || customer.email != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      [customer.phone, customer.email]
                          .where((e) => e != null && e.isNotEmpty)
                          .join(' • '),
                      style: TextStyle(
                          color: colors.onSurfaceAt(0.6), fontSize: 13),
                    ),
                  ],
                  if (customer.notes != null &&
                      customer.notes!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.customerNotes,
                      style: TextStyle(
                          color: colors.onSurfaceAt(0.5), fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      customer.notes!,
                      style: TextStyle(color: colors.onSurface, fontSize: 15),
                    ),
                  ],
                  if (customer.photoPath != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.appointmentPhoto,
                      style: TextStyle(
                          color: colors.onSurfaceAt(0.5), fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<String>(
                      future: repository.getPhotoUrl(customer.photoPath!),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return Container(
                            height: 180,
                            decoration: BoxDecoration(
                              color: colors.onSurfaceAt(0.05),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: CircularProgressIndicator(
                                  color: colors.primary, strokeWidth: 2),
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
                                  borderRadius: BorderRadius.circular(16),
                                  child:
                                      Image.network(url, fit: BoxFit.contain),
                                ),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(
                              url,
                              height: 220,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 100,
                                alignment: Alignment.center,
                                child: Icon(Icons.broken_image,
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
    return InkWell(
      onTap: () => _showDetail(context),
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isNew
            ? colors.primary.withValues(alpha: 0.08)
            : colors.onSurfaceAt(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: _isNew
                ? colors.primary.withValues(alpha: 0.4)
                : colors.onSurfaceAt(0.08)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: colors.primary.withValues(alpha: 0.2),
            child: Text(
              customer.name.isNotEmpty
                  ? toUpperCaseForLocale(
                      customer.name[0], Localizations.localeOf(context))
                  : '?',
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.name,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // Telefon ve e-posta Expanded + ellipsis: ikisi de sabit
                // genişlikteyken uzun bir e-posta dar bir telefonda satırı
                // taşırıyordu. Kartta kısaltılıyorlar, detay sayfasında tam
                // hâlleri duruyor.
                if (customer.phone != null && customer.phone!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.phone, size: 14, color: colors.onSurfaceAt(0.5)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          customer.phone!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.onSurfaceAt(0.7), fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
                if (customer.email != null && customer.email!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.email_outlined, size: 14, color: colors.onSurfaceAt(0.5)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          customer.email!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.onSurfaceAt(0.7), fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: colors.error),
            onPressed: () => _confirmAnonymize(context, customer),
          )
        ],
      ),
          ),
          if (_isNew)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.customerNewBadge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
        ],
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
        backgroundColor: colors.surfaceContainerHighest,
        title: Text(l10n.customersAnonymizeDialogTitle,
            style: TextStyle(color: colors.onSurface)),
        content: Text(
          l10n.customersAnonymizeDialogBody(customer.name),
          style: TextStyle(color: colors.onSurfaceAt(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel,
                style: TextStyle(color: colors.onSurfaceAt(0.7))),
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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.onSurface),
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
      style: TextStyle(color: colors.onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
        prefixIcon: Icon(icon, color: colors.onSurfaceAt(0.54)),
        filled: true,
        fillColor: colors.onSurfaceAt(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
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
    final colors = Theme.of(context).colorScheme;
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

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: (owes ? colors.error : colors.secondary)
                .withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (owes ? colors.error : colors.secondary)
                  .withValues(alpha: 0.22),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row(l10n.balanceTotalAgreed, formatter.format(agreed), colors),
              const SizedBox(height: 4),
              _row(l10n.balanceTotalPaid, formatter.format(paid), colors),
              const Divider(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      owes ? l10n.balanceDue : l10n.balanceSettled,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: owes ? colors.error : colors.secondary,
                      ),
                    ),
                  ),
                  if (owes) ...[
                    const SizedBox(width: 12),
                    Text(
                      formatter.format(remaining),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.error,
                      ),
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

  Widget _row(String label, String value, ColorScheme colors) {
    return Row(
      children: [
        // Etiket esnek, tutar değil: Türkçe etiketler uzun ("Toplam anlaşılan
        // tutar") ve ikisi de sabit genişlikteyken dar bir telefonda satır
        // taşıyordu. Kısaltılacak taraf her zaman etiket olmalı, tutar değil.
        Expanded(
          child: Text(label,
              style: TextStyle(fontSize: 13, color: colors.onSurfaceAt(0.6))),
        ),
        const SizedBox(width: 12),
        Text(value,
            style: TextStyle(fontSize: 13, color: colors.onSurface)),
      ],
    );
  }
}
