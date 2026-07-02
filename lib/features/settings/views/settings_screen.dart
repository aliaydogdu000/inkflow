import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../subscription/bloc/subscription_bloc.dart';
import '../bloc/studio_bloc.dart';

const _kPrimary = Color(0xFFBB86FC);
const _kSecondary = Color(0xFF03DAC6);
const _kError = Color(0xFFCF6679);
const _kSurface = Color(0xFF1E1E1E);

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authState = context.watch<AuthBloc>().state;
    final email = authState is Authenticated ? authState.email : null;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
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
              backgroundColor: _kError.withValues(alpha: 0.9),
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
                    return _SettingsTile(
                      icon: Icons.storefront_outlined,
                      title: l10n.settingsStudioName,
                      subtitle: loaded.studio.name,
                      trailing: loaded.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: _kPrimary),
                            )
                          : const Icon(Icons.edit_outlined,
                              size: 18, color: _kPrimary),
                      onTap: loaded.isSaving
                          ? null
                          : () =>
                              _showEditStudioNameDialog(loaded.studio.name),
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
                          _kSecondary
                        ),
                      SubscriptionTrial(info: final info) => (
                          l10n.settingsSubscriptionTrial(info.trialDaysLeft),
                          _kPrimary
                        ),
                      _ => (l10n.settingsSubscriptionExpired, _kError),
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
                _SettingsTile(
                  icon: Icons.language_rounded,
                  title: l10n.settingsLanguage,
                  subtitle: l10n.settingsLanguageAutomatic,
                ),
              ],
            ),
            const SizedBox(height: 32),
            Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kError.withValues(alpha: 0.2),
                  foregroundColor: _kError,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: _kError.withValues(alpha: 0.5)),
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
    return AlertDialog(
      backgroundColor: _kSurface,
      title: Text(l10n.settingsStudioName,
          style: const TextStyle(color: Colors.white)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(l10n.save, style: const TextStyle(color: _kPrimary)),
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
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Colors.white.withValues(alpha: 0.5),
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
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
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: _kPrimary),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 15),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              style: TextStyle(
                color: subtitleColor ?? Colors.white.withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
      trailing: trailing,
    );
  }
}
