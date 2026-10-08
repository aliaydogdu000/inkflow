import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:signature/signature.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../l10n/app_localizations.dart';
import '../../../data/models/consent_form_model.dart';
import '../../../data/repositories/consent_form_repository.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/consent_form_bloc.dart';
import '../bloc/consent_form_event.dart';
import '../bloc/consent_form_state.dart';
import '../templates/form_templates.dart';

/// Data-privacy region, derived from the studio's currency (a reasonable
/// proxy already collected — TRY studios operate under KVKK, EUR under
/// GDPR, USD under CCPA/HIPAA-lite) rather than adding a separate column.
enum ComplianceRegion { tr, eu, us }

ComplianceRegion _regionForCurrency(AppCurrency currency) {
  return switch (currency) {
    AppCurrency.tryLira => ComplianceRegion.tr,
    AppCurrency.euro => ComplianceRegion.eu,
    AppCurrency.usDollar => ComplianceRegion.us,
  };
}

/// Bump when the region-specific consent text changes, so historical
/// consent_forms rows record exactly which wording the customer agreed to.
const _kConsentTextVersion = 1;

/// Template-driven form renderer: statements become switch tiles, text
/// fields become TextFormFields, and every template gets the fixed
/// region-consent section (compliance §3.4) plus a mandatory signature.
/// form_data is written flat (field id → answer) — intake's field ids equal
/// the pre-template fixed form's keys, so legacy rows render unchanged.
class ConsentFormScreen extends StatefulWidget {
  final String appointmentId;
  final String customerId;
  final FormTemplate template;
  final ConsentFormModel? existingForm;

  const ConsentFormScreen({
    super.key,
    required this.appointmentId,
    required this.customerId,
    required this.template,
    this.existingForm,
  });

  @override
  State<ConsentFormScreen> createState() => _ConsentFormScreenState();
}

class _ConsentFormScreenState extends State<ConsentFormScreen> {
  late SignatureController _signatureController;
  bool _signatureControllerInitialized = false;

  final Map<String, bool> _statements = {};
  final Map<String, TextEditingController> _textControllers = {};
  bool _regionConsent = false;

  bool get _isReadOnly => widget.existingForm != null;

  @override
  void initState() {
    super.initState();
    final studioState = context.read<StudioBloc>().state;
    if (studioState is! StudioLoaded) {
      context.read<StudioBloc>().add(const LoadStudio());
    }

    final existingData = widget.existingForm?.formData;
    for (final field in widget.template.fields) {
      switch (field.kind) {
        case ConsentFieldKind.statement:
          _statements[field.id] = existingData?[field.id] as bool? ?? false;
        case ConsentFieldKind.text:
          _textControllers[field.id] = TextEditingController(
            text: existingData?[field.id] as String? ?? '',
          );
      }
    }
    _regionConsent = existingData?['regionConsent']?['accepted'] ?? false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_signatureControllerInitialized) {
      // Pen color must contrast with the signature pad background, which
      // itself follows the theme — so this needs Theme.of(context), which
      // isn't safely available in initState().
      _signatureController = SignatureController(
        penStrokeWidth: 3,
        penColor: Theme.of(context).colorScheme.onSurface,
        exportBackgroundColor: Colors.transparent,
      );
      _signatureControllerInitialized = true;
    }
  }

  @override
  void dispose() {
    _signatureController.dispose();
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _requiredFieldsComplete() {
    for (final field in widget.template.fields) {
      if (!field.isRequired) continue;
      final ok = switch (field.kind) {
        ConsentFieldKind.statement => _statements[field.id] == true,
        ConsentFieldKind.text =>
          _textControllers[field.id]!.text.trim().isNotEmpty,
      };
      if (!ok) return false;
    }
    return _regionConsent;
  }

  void _submitForm() async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    if (!_requiredFieldsComplete()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(l10n.formValidationAllRequired),
            backgroundColor: colors.error),
      );
      return;
    }

    if (_signatureController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.consentValidationSignatureRequired), backgroundColor: colors.error),
      );
      return;
    }

    final signatureBytes = await _signatureController.toPngBytes();
    if (signatureBytes == null) return;

    if (!mounted) return;

    final studioState = context.read<StudioBloc>().state;
    final region = studioState is StudioLoaded
        ? _regionForCurrency(studioState.studio.currency)
        : ComplianceRegion.tr;

    final formData = <String, dynamic>{
      for (final field in widget.template.fields)
        field.id: switch (field.kind) {
          ConsentFieldKind.statement => _statements[field.id] ?? false,
          ConsentFieldKind.text => _textControllers[field.id]!.text.trim(),
        },
      'regionConsent': {
        'region': region.name,
        'accepted': _regionConsent,
        'consentTextVersion': _kConsentTextVersion,
        'acceptedAt': DateTime.now().toUtc().toIso8601String(),
      },
    };

    final form = ConsentFormModel(
      customerId: widget.customerId,
      appointmentId: widget.appointmentId,
      formType: widget.template.type.dbValue,
      formData: formData,
    );

    context.read<ConsentFormBloc>().add(
      SubmitFormRequested(
        form: form,
        signatureBytes: signatureBytes,
        appointmentId: widget.appointmentId,
      ),
    );
  }

  String _regionConsentText(AppLocalizations l10n, ComplianceRegion region) {
    return switch (region) {
      ComplianceRegion.tr => l10n.consentRegionTR,
      ComplianceRegion.eu => l10n.consentRegionEU,
      ComplianceRegion.us => l10n.consentRegionUS,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final studioState = context.watch<StudioBloc>().state;
    final region = studioState is StudioLoaded
        ? _regionForCurrency(studioState.studio.currency)
        : ComplianceRegion.tr;

    return BlocListener<ConsentFormBloc, ConsentFormState>(
      listener: (context, state) {
        if (state is ConsentFormSubmitted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.consentFormSaved)),
          );
          Navigator.of(context).pop(true); // Return true to indicate success
        } else if (state is ConsentFormError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: colors.error),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.template.title(l10n)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final field in widget.template.fields)
                switch (field.kind) {
                  ConsentFieldKind.statement => _buildSwitchListTile(
                      colors: colors,
                      title: field.label(l10n),
                      subtitle: field.isRequired ? null : l10n.formFieldOptional,
                      value: _statements[field.id] ?? false,
                      onChanged: _isReadOnly
                          ? null
                          : (v) => setState(() => _statements[field.id] = v),
                    ),
                  ConsentFieldKind.text => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        controller: _textControllers[field.id],
                        enabled: !_isReadOnly,
                        decoration: InputDecoration(
                          labelText: field.label(l10n),
                        ),
                      ),
                    ),
                },
              const SizedBox(height: 16),
              SectionLabel(l10n.dataPrivacyConsent),
              const SizedBox(height: 8),
              _buildSwitchListTile(
                colors: colors,
                title: _regionConsentText(l10n, region),
                value: _regionConsent,
                onChanged: _isReadOnly ? null : (v) => setState(() => _regionConsent = v),
              ),
              const SizedBox(height: 24),
              SectionLabel(l10n.signature),
              const SizedBox(height: 8),

              if (_isReadOnly && widget.existingForm?.signaturePath != null)
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: AppColors.of(context).card,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.of(context).line),
                  ),
                  child: Center(
                    child: FutureBuilder<String>(
                      future: context
                          .read<ConsentFormRepository>()
                          .getSignatureUrl(widget.existingForm!.signaturePath!),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const CircularProgressIndicator(strokeWidth: 2);
                        }
                        return Image.network(
                          snapshot.data!,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.of(context).faint,
                          ),
                        );
                      },
                    ),
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.of(context).card,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: AppColors.of(context).line),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: Signature(
                          controller: _signatureController,
                          height: 200,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _signatureController.clear(),
                        icon: const Icon(Icons.clear, size: 18),
                        label: Text(l10n.clearSignature),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 40),
              if (!_isReadOnly)
                BlocBuilder<ConsentFormBloc, ConsentFormState>(
                  builder: (context, state) {
                    final isLoading = state is ConsentFormLoading || state is ConsentFormSignatureUploading;
                    return SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _submitForm,
                        child: isLoading
                            ? const SizedBox(
                                width: 24, height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(l10n.confirmAndSubmit),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchListTile({
    required ColorScheme colors,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.of(context).line),
      ),
      // Material(transparency) so SwitchListTile ink splashes paint above
      // the DecoratedBox background instead of being hidden behind it.
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
          subtitle: subtitle == null
              ? null
              : Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
