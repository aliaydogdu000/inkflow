import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/enums/app_currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/turkish_case.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../subscription/bloc/subscription_bloc.dart';
import '../bloc/locale_cubit.dart';
import '../bloc/studio_bloc.dart';
import '../bloc/theme_cubit.dart';
import 'booking_link_screen.dart';
import 'services_screen.dart';

// Live GitHub Pages deployment (repo: aliaydogdu000/inkflow-booking, custom
// domain via Squarespace DNS CNAME). Source of truth is public/booking.html —
// republish there when it changes.
const _kBookingPageBaseUrl = 'https://booking.inkflowpro.studio/';

String bookingUrlForSlug(String slug) => '$_kBookingPageBaseUrl?studio=$slug';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    final state = context.read<StudioBloc>().state;
    if (state is! StudioLoaded) {
      context.read<StudioBloc>().add(const LoadStudio());
    }
  }

  Future<void> _showEditStudioNameDialog(String currentName) async {
    final bloc = context.read<StudioBloc>();

    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _EditStudioNameDialog(currentName: currentName),
    );

    if (newName != null && newName.isNotEmpty && newName != currentName) {
      bloc.add(UpdateStudioName(newName));
    }
  }

  Future<void> _showCurrencyPickerDialog(AppCurrency currentCurrency) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final bloc = context.read<StudioBloc>();

    final selected = await showDialog<AppCurrency>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        backgroundColor: colors.surfaceContainerHighest,
        title: Text(l10n.settingsCurrency,
            style: TextStyle(color: colors.onSurface)),
        children: AppCurrency.values.map((currency) {
          final isSelected = currency == currentCurrency;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(currency),
            child: Row(
              children: [
                Text(currency.symbol,
                    style: TextStyle(
                        color: colors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _currencyLabel(l10n, currency),
                    style: TextStyle(color: colors.onSurface),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_rounded, color: colors.secondary, size: 20),
              ],
            ),
          );
        }).toList(),
      ),
    );

    if (selected != null && selected != currentCurrency) {
      bloc.add(UpdateStudioCurrency(selected));
    }
  }

  Future<void> _showThemePickerDialog(ThemeMode currentMode) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<ThemeCubit>();

    const options = [
      (ThemeMode.system, Icons.brightness_auto_rounded),
      (ThemeMode.light, Icons.light_mode_rounded),
      (ThemeMode.dark, Icons.dark_mode_rounded),
    ];

    final selected = await showDialog<ThemeMode>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        backgroundColor: colors.surfaceContainerHighest,
        title:
            Text(l10n.settingsTheme, style: TextStyle(color: colors.onSurface)),
        children: options.map((option) {
          final (mode, icon) = option;
          final isSelected = mode == currentMode;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(mode),
            child: Row(
              children: [
                Icon(icon, color: colors.primary, size: 20),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _themeLabel(l10n, mode),
                    style: TextStyle(color: colors.onSurface),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_rounded, color: colors.secondary, size: 20),
              ],
            ),
          );
        }).toList(),
      ),
    );

    if (selected != null && selected != currentMode) {
      cubit.setThemeMode(selected);
    }
  }

  Future<void> _showLanguagePickerDialog(Locale? currentLocale) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<LocaleCubit>();

    // Sentinel: '' = automatic (follow device), otherwise a language code.
    final options = [
      ('', Icons.brightness_auto_rounded, l10n.settingsLanguageAutomatic),
      ('tr', Icons.language_rounded, l10n.languageTurkish),
      ('en', Icons.language_rounded, l10n.languageEnglish),
    ];
    final currentCode = currentLocale?.languageCode ?? '';

    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        backgroundColor: colors.surfaceContainerHighest,
        title: Text(l10n.settingsLanguage,
            style: TextStyle(color: colors.onSurface)),
        children: options.map((option) {
          final (code, icon, label) = option;
          final isSelected = code == currentCode;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(code),
            child: Row(
              children: [
                Icon(icon, color: colors.primary, size: 20),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(label, style: TextStyle(color: colors.onSurface)),
                ),
                if (isSelected)
                  Icon(Icons.check_rounded, color: colors.secondary, size: 20),
              ],
            ),
          );
        }).toList(),
      ),
    );

    if (selected != null && selected != currentCode) {
      cubit.setLocale(selected.isEmpty ? null : Locale(selected));
    }
  }

  String _currencyLabel(AppLocalizations l10n, AppCurrency currency) {
    return switch (currency) {
      AppCurrency.tryLira => l10n.currencyTRY,
      AppCurrency.usDollar => l10n.currencyUSD,
      AppCurrency.euro => l10n.currencyEUR,
    };
  }

  String _themeLabel(AppLocalizations l10n, ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => l10n.themeSystem,
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final authState = context.watch<AuthBloc>().state;
    final email = authState is Authenticated ? authState.email : null;
    final themeMode = context.watch<ThemeCubit>().state;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          l10n.navSettings,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: BlocListener<StudioBloc, StudioState>(
        listenWhen: (previous, current) =>
            current is StudioLoaded && current.saveFailed,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.settingsStudioUpdateFailed),
              backgroundColor: colors.error.withValues(alpha: 0.9),
            ),
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionHeader(title: l10n.settingsAccount),
            _SettingsCard(
              children: [
                _SettingsTile(
                  icon: Icons.person_outline_rounded,
                  title: l10n.email,
                  subtitle: email ?? '—',
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: l10n.settingsStudio),
            _SettingsCard(
              children: [
                BlocBuilder<StudioBloc, StudioState>(
                  builder: (context, state) {
                    if (state is StudioLoading || state is StudioInitial) {
                      return const _SettingsTile(
                        icon: Icons.storefront_outlined,
                        title: '…',
                        subtitle: '',
                      );
                    }
                    if (state is StudioError) {
                      return _SettingsTile(
                        icon: Icons.error_outline_rounded,
                        title: l10n.settingsStudioLoadFailed,
                        subtitle: l10n.retry,
                        onTap: () =>
                            context.read<StudioBloc>().add(const LoadStudio()),
                      );
                    }
                    final loaded = state as StudioLoaded;
                    return Column(
                      children: [
                        _SettingsTile(
                          icon: Icons.storefront_outlined,
                          title: l10n.settingsStudioName,
                          subtitle: loaded.studio.name,
                          trailing: loaded.isSaving
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: colors.primary),
                                )
                              : Icon(Icons.edit_outlined,
                                  size: 18, color: colors.primary),
                          onTap: loaded.isSaving
                              ? null
                              : () => _showEditStudioNameDialog(
                                  loaded.studio.name),
                        ),
                        Divider(
                            height: 1, color: colors.onSurfaceAt(0.06)),
                        _SettingsTile(
                          icon: loaded.studio.currency.icon,
                          title: l10n.settingsCurrency,
                          subtitle:
                              '${loaded.studio.currency.symbol} ${_currencyLabel(l10n, loaded.studio.currency)}',
                          trailing: loaded.isSaving
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: colors.primary),
                                )
                              : Icon(Icons.chevron_right_rounded,
                                  size: 20, color: colors.primary),
                          onTap: loaded.isSaving
                              ? null
                              : () => _showCurrencyPickerDialog(
                                  loaded.studio.currency),
                        ),
                        Divider(
                            height: 1, color: colors.onSurfaceAt(0.06)),
                        _SettingsTile(
                          icon: Icons.link_rounded,
                          title: l10n.settingsBookingLink,
                          subtitle: bookingUrlForSlug(loaded.studio.slug),
                          trailing: Icon(Icons.chevron_right_rounded,
                              size: 20, color: colors.onSurfaceAt(0.38)),
                          // Eskiden dokunmak yalnızca kopyalıyordu; artık QR
                          // ve paylaşımı da olan ekranı açıyor, kopyalama
                          // orada duruyor.
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BookingLinkScreen(
                                url: bookingUrlForSlug(loaded.studio.slug),
                                studioName: loaded.studio.name,
                              ),
                            ),
                          ),
                        ),
                        Divider(
                            height: 1, color: colors.onSurfaceAt(0.06)),
                        _SettingsTile(
                          icon: Icons.design_services_outlined,
                          title: l10n.settingsServices,
                          subtitle: l10n.settingsServicesSubtitle,
                          trailing: Icon(Icons.chevron_right_rounded,
                              size: 20, color: colors.onSurfaceAt(0.38)),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ServicesScreen(),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: l10n.settingsSubscription),
            _SettingsCard(
              children: [
                BlocBuilder<SubscriptionBloc, SubscriptionState>(
                  builder: (context, state) {
                    final (label, color) = switch (state) {
                      SubscriptionActive() => (
                          l10n.settingsSubscriptionActive,
                          colors.secondary
                        ),
                      SubscriptionTrial(info: final info) => (
                          l10n.settingsSubscriptionTrial(info.trialDaysLeft),
                          colors.primary
                        ),
                      _ => (l10n.settingsSubscriptionExpired, colors.error),
                    };
                    return _SettingsTile(
                      icon: Icons.workspace_premium_outlined,
                      title: l10n.settingsSubscriptionStatus,
                      subtitle: label,
                      subtitleColor: color,
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: l10n.settingsLanguage),
            _SettingsCard(
              children: [
                BlocBuilder<LocaleCubit, Locale?>(
                  builder: (context, localeOverride) {
                    final subtitle = switch (localeOverride?.languageCode) {
                      'tr' => l10n.languageTurkish,
                      'en' => l10n.languageEnglish,
                      _ => l10n.settingsLanguageAutomatic,
                    };
                    return _SettingsTile(
                      icon: Icons.language_rounded,
                      title: l10n.settingsLanguage,
                      subtitle: subtitle,
                      trailing: Icon(Icons.chevron_right_rounded,
                          size: 20, color: colors.primary),
                      onTap: () => _showLanguagePickerDialog(localeOverride),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionHeader(title: l10n.settingsAppearance),
            _SettingsCard(
              children: [
                _SettingsTile(
                  icon: Icons.palette_outlined,
                  title: l10n.settingsTheme,
                  subtitle: _themeLabel(l10n, themeMode),
                  trailing: Icon(Icons.chevron_right_rounded,
                      size: 20, color: colors.primary),
                  onTap: () => _showThemePickerDialog(themeMode),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.error.withValues(alpha: 0.2),
                  foregroundColor: colors.error,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: colors.error.withValues(alpha: 0.5)),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: Text(
                  l10n.settingsLogout,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  context.read<AuthBloc>().add(const SignOutRequested());
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Owns its TextEditingController's lifecycle via State.dispose(), which
/// Flutter calls only once the dialog's exit transition truly finishes —
/// unlike disposing a controller right after `await showDialog()` returns,
/// which races the still-animating TextField and crashes.
class _EditStudioNameDialog extends StatefulWidget {
  final String currentName;

  const _EditStudioNameDialog({required this.currentName});

  @override
  State<_EditStudioNameDialog> createState() => _EditStudioNameDialogState();
}

class _EditStudioNameDialogState extends State<_EditStudioNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: colors.surfaceContainerHighest,
      title: Text(l10n.settingsStudioName,
          style: TextStyle(color: colors.onSurface)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        style: TextStyle(color: colors.onSurface),
        decoration: InputDecoration(
          filled: true,
          fillColor: colors.onSurfaceAt(0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel, style: TextStyle(color: colors.onSurfaceAt(0.7))),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(l10n.save, style: TextStyle(color: colors.primary)),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        // Not String.toUpperCase(): that renders "Dil" as "DIL" in Turkish.
        toUpperCaseForLocale(title, Localizations.localeOf(context)),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: colors.onSurfaceAt(0.5),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onSurfaceAt(0.08)),
      ),
      // Material(transparency) so ListTile ink splashes paint above the
      // DecoratedBox background instead of being hidden behind it.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.subtitleColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: colors.primary),
      title: Text(
        title,
        style: TextStyle(color: colors.onSurface, fontSize: 15),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              style: TextStyle(
                color: subtitleColor ?? colors.onSurfaceAt(0.6),
                fontSize: 13,
              ),
            ),
      trailing: trailing,
    );
  }
}
