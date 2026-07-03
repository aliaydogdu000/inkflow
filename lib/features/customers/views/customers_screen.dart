import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:inkflow/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/customer_model.dart';
import '../bloc/customer_bloc.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _searchController = TextEditingController();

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
        ),
        body: BlocBuilder<CustomerBloc, CustomerState>(
          builder: (context, state) {
            if (state is CustomerLoading) {
              return Center(
                child: CircularProgressIndicator(color: colors.primary),
              );
            } else if (state is CustomerLoaded) {
              final customers = state.customers;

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
                padding: const EdgeInsets.all(16),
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onSurfaceAt(0.08)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: colors.primary.withValues(alpha: 0.2),
            child: Text(
              customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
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
                if (customer.phone != null && customer.phone!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.phone, size: 14, color: colors.onSurfaceAt(0.5)),
                      const SizedBox(width: 6),
                      Text(
                        customer.phone!,
                        style: TextStyle(color: colors.onSurfaceAt(0.7), fontSize: 14),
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
                      Text(
                        customer.email!,
                        style: TextStyle(color: colors.onSurfaceAt(0.7), fontSize: 14),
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
