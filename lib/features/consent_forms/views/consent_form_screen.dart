import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:signature/signature.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../data/models/consent_form_model.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../bloc/consent_form_bloc.dart';
import '../bloc/consent_form_event.dart';
import '../bloc/consent_form_state.dart';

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

class ConsentFormScreen extends StatefulWidget {
  final String appointmentId;
  final String customerId;
  final ConsentFormModel? existingForm;

  const ConsentFormScreen({
    super.key,
    required this.appointmentId,
    required this.customerId,
    this.existingForm,
  });

  @override
  State<ConsentFormScreen> createState() => _ConsentFormScreenState();
}

class _ConsentFormScreenState extends State<ConsentFormScreen> {
  late SignatureController _signatureController;
  bool _signatureControllerInitialized = false;

  bool _isAdult = false;
  bool _noBloodDisease = false;
  bool _noSkinDisease = false;
  bool _confirmSterile = false;
  bool _regionConsent = false;

  bool get _isReadOnly => widget.existingForm != null;

  @override
  void initState() {
    super.initState();
    final studioState = context.read<StudioBloc>().state;
    if (studioState is! StudioLoaded) {
      context.read<StudioBloc>().add(const LoadStudio());
    }
    if (_isReadOnly) {
      final data = widget.existingForm!.formData;
      _isAdult = data['isAdult'] ?? false;
      _noBloodDisease = data['noBloodDisease'] ?? false;
      _noSkinDisease = data['noSkinDisease'] ?? false;
      _confirmSterile = data['confirmSterile'] ?? false;
      _regionConsent = data['regionConsent']?['accepted'] ?? false;
    }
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
    super.dispose();
  }

  void _submitForm() async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    if (!_isAdult ||
        !_noBloodDisease ||
        !_noSkinDisease ||
        !_confirmSterile ||
        !_regionConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.consentValidationAllRequired), backgroundColor: colors.error),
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

    final form = ConsentFormModel(
      customerId: widget.customerId,
      appointmentId: widget.appointmentId,
      formData: {
        'isAdult': _isAdult,
        'noBloodDisease': _noBloodDisease,
        'noSkinDisease': _noSkinDisease,
        'confirmSterile': _confirmSterile,
        'regionConsent': {
          'region': region.name,
          'accepted': _regionConsent,
          'consentTextVersion': _kConsentTextVersion,
          'acceptedAt': DateTime.now().toUtc().toIso8601String(),
        },
      },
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
            SnackBar(content: Text(l10n.consentFormSaved), backgroundColor: colors.secondary),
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
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(l10n.consentFormTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                l10n.healthQuestions,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primary),
              ),
              const SizedBox(height: 16),
              _buildSwitchListTile(
                colors: colors,
                title: l10n.questionAdult,
                value: _isAdult,
                onChanged: _isReadOnly ? null : (v) => setState(() => _isAdult = v),
              ),
              _buildSwitchListTile(
                colors: colors,
                title: l10n.questionBloodDisease,
                value: _noBloodDisease,
                onChanged: _isReadOnly ? null : (v) => setState(() => _noBloodDisease = v),
              ),
              _buildSwitchListTile(
                colors: colors,
                title: l10n.questionSkinDisease,
                value: _noSkinDisease,
                onChanged: _isReadOnly ? null : (v) => setState(() => _noSkinDisease = v),
              ),
              _buildSwitchListTile(
                colors: colors,
                title: l10n.questionSterile,
                value: _confirmSterile,
                onChanged: _isReadOnly ? null : (v) => setState(() => _confirmSterile = v),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.dataPrivacyConsent,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primary),
              ),
              const SizedBox(height: 16),
              _buildSwitchListTile(
                colors: colors,
                title: _regionConsentText(l10n, region),
                value: _regionConsent,
                onChanged: _isReadOnly ? null : (v) => setState(() => _regionConsent = v),
              ),
              const SizedBox(height: 32),
              Text(
                l10n.signature,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primary),
              ),
              const SizedBox(height: 16),

              if (_isReadOnly && widget.existingForm?.signaturePath != null)
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: colors.onSurfaceAt(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.onSurfaceAt(0.1)),
                  ),
                  child: Center(
                    child: Image.network(
                      Supabase.instance.client.storage.from('signatures').getPublicUrl(widget.existingForm!.signaturePath!),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(Icons.broken_image, color: colors.onSurfaceAt(0.54)),
                    ),
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: colors.onSurfaceAt(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.onSurfaceAt(0.1)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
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
                        icon: Icon(Icons.clear, color: colors.onSurfaceAt(0.54), size: 18),
                        label: Text(l10n.clearSignature, style: TextStyle(color: colors.onSurfaceAt(0.54))),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 40),
              if (!_isReadOnly)
                BlocBuilder<ConsentFormBloc, ConsentFormState>(
                  builder: (context, state) {
                    final isLoading = state is ConsentFormLoading || state is ConsentFormSignatureUploading;
                    return ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: isLoading ? null : _submitForm,
                      child: isLoading
                          ? const SizedBox(
                              width: 24, height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              l10n.confirmAndSubmit,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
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

  Widget _buildSwitchListTile({required ColorScheme colors, required String title, required bool value, required ValueChanged<bool>? onChanged}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.onSurfaceAt(0.05)),
      ),
      // Material(transparency) so SwitchListTile ink splashes paint above
      // the DecoratedBox background instead of being hidden behind it.
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
        title: Text(title, style: TextStyle(color: colors.onSurface, fontSize: 15)),
        value: value,
        onChanged: onChanged,
        activeThumbColor: colors.secondary,
        ),
      ),
    );
  }
}
