import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/turkish_case.dart';
import '../../../data/models/artist_model.dart';
import '../../../l10n/app_localizations.dart';
import '../bloc/staff_bloc.dart';

const List<String> _kDayOrder = [
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
  'sun',
];

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    context.read<StaffBloc>().add(LoadArtists(query: query));
  }

  void _showInviteDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<StaffBloc>(),
        child: const _InviteArtistDialog(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return BlocListener<StaffBloc, StaffState>(
      listener: (context, state) {
        if (state is StaffError) {
          final isEmailWarning =
              state.message == StaffBloc.inviteEmailNotSent;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(isEmailWarning
                    ? l10n.staffInviteEmailNotSent
                    : state.message),
                backgroundColor:
                    isEmailWarning ? const Color(0xFFFFB74D) : colors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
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
                hintText: l10n.searchStaff,
                hintStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                prefixIcon: Icon(Icons.search, color: colors.onSurfaceAt(0.54)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ),
        body: BlocBuilder<StaffBloc, StaffState>(
          builder: (context, state) {
            if (state is StaffLoading || state is StaffInitial) {
              return Center(
                child: CircularProgressIndicator(color: colors.primary),
              );
            }
            if (state is StaffLoaded) {
              // Pull-to-refresh: working hours can change from another
              // device/account, so the list must be refreshable in place.
              Future<void> refresh() async {
                final bloc = context.read<StaffBloc>();
                bloc.add(const LoadArtists());
                await bloc.stream
                    .firstWhere((s) => s is StaffLoaded || s is StaffError);
              }

              if (state.artists.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.badge_outlined,
                          size: 64, color: colors.onSurfaceAt(0.2)),
                      const SizedBox(height: 16),
                      Text(
                        l10n.staffEmptyState,
                        style: TextStyle(
                            color: colors.onSurfaceAt(0.5), fontSize: 16),
                      ),
                    ],
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: refresh,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Bottom inset clears the FAB (owner-only, but the same
                  // gap existed) so the last card isn't hidden behind it.
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: state.artists.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final artist = state.artists[index];
                    return _ArtistCard(
                      artist: artist,
                      isOwner: state.isOwner,
                      isSelf: artist.id == state.currentArtist?.id,
                      // Demoting the last owner leaves the studio with nobody
                      // who can invite, promote or remove anyone — and no way
                      // back, since promoting needs an owner. The RPC refuses
                      // it too; this just keeps the option out of sight.
                      isLastOwner: artist.isOwner &&
                          state.artists.where((a) => a.isOwner).length == 1,
                    );
                  },
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
        floatingActionButton: BlocBuilder<StaffBloc, StaffState>(
          builder: (context, state) {
            final isOwner = state is StaffLoaded && state.isOwner;
            if (!isOwner) return const SizedBox.shrink();
            return FloatingActionButton.extended(
              heroTag: 'staff_fab',
              onPressed: () => _showInviteDialog(context),
              backgroundColor: colors.primary,
              icon: const Icon(Icons.person_add_alt_rounded, color: Colors.white),
              label: Text(
                l10n.staffInviteArtist,
                style:
                    const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ArtistCard extends StatelessWidget {
  final ArtistModel artist;
  final bool isOwner;
  final bool isSelf;

  /// True when this row is the only owner the studio has.
  final bool isLastOwner;

  const _ArtistCard({
    required this.artist,
    required this.isOwner,
    required this.isSelf,
    required this.isLastOwner,
  });

  String _workingHoursSummary(AppLocalizations l10n) {
    final enabledDays = <String>[];
    String? start;
    String? end;
    var uniform = true;

    for (final day in _kDayOrder) {
      final entry = artist.workingHours[day] as Map<String, dynamic>?;
      if (entry == null || entry['enabled'] != true) continue;
      enabledDays.add(day);
      final s = entry['start'] as String?;
      final e = entry['end'] as String?;
      if (start == null) {
        start = s;
        end = e;
      } else if (start != s || end != e) {
        uniform = false;
      }
    }

    if (enabledDays.isEmpty) return '—';
    if (uniform && start != null && end != null) {
      final days = enabledDays.map((d) => _dayLabel(l10n, d)).join(', ');
      return '$days $start–$end';
    }
    // Mixed schedules: list each enabled day with its own hours; the row
    // already ellipsizes overflow.
    return enabledDays.map((d) {
      final entry = artist.workingHours[d] as Map<String, dynamic>;
      return '${_dayLabel(l10n, d)} ${entry['start']}–${entry['end']}';
    }).join(' · ');
  }

  String _dayLabel(AppLocalizations l10n, String day) {
    return switch (day) {
      'mon' => l10n.staffDayMon,
      'tue' => l10n.staffDayTue,
      'wed' => l10n.staffDayWed,
      'thu' => l10n.staffDayThu,
      'fri' => l10n.staffDayFri,
      'sat' => l10n.staffDaySat,
      _ => l10n.staffDaySun,
    };
  }

  void _showActions(BuildContext context) {
    final bloc = context.read<StaffBloc>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: _ArtistActionsSheet(
          artist: artist,
          isOwner: isOwner,
          isSelf: isSelf,
          isLastOwner: isLastOwner,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    // Owners can manage every row; everyone can at least open their own row
    // to edit their working hours (the sheet itself hides owner-only actions).
    final canOpen = isOwner || isSelf;

    return InkWell(
      onTap: canOpen ? () => _showActions(context) : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
                artist.name.isNotEmpty
                    ? toUpperCaseForLocale(
                        artist.name[0], Localizations.localeOf(context))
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          artist.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _Badge(
                        label: artist.isOwner
                            ? l10n.staffRoleOwner
                            : l10n.staffRoleArtist,
                        color: artist.isOwner ? colors.secondary : colors.primary,
                      ),
                      if (artist.isInvited) ...[
                        const SizedBox(width: 6),
                        _Badge(
                          label: l10n.staffStatusInvited,
                          color: colors.onSurfaceAt(0.4),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: 14, color: colors.onSurfaceAt(0.5)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _workingHoursSummary(l10n),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: colors.onSurfaceAt(0.7), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (canOpen)
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceAt(0.4)),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _ArtistActionsSheet extends StatelessWidget {
  final ArtistModel artist;
  final bool isOwner;
  final bool isSelf;

  /// True when this row is the only owner the studio has.
  final bool isLastOwner;

  const _ArtistActionsSheet({
    required this.artist,
    required this.isOwner,
    required this.isSelf,
    required this.isLastOwner,
  });

  Future<void> _editWorkingHours(BuildContext context) async {
    final bloc = context.read<StaffBloc>();
    Navigator.of(context).pop();
    final hours = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _WorkingHoursDialog(artist: artist),
    );
    if (hours != null && artist.id != null) {
      bloc.add(UpdateWorkingHours(id: artist.id!, workingHours: hours));
    }
  }

  Future<void> _editCommission(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final bloc = context.read<StaffBloc>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();

    final rate = await showDialog<double>(
      context: context,
      builder: (_) => _CommissionDialog(artist: artist),
    );

    if (rate == null || artist.id == null) return;
    bloc.add(UpdateArtistCommission(id: artist.id!, rate: rate));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.staffCommissionUpdated)));
  }

  Future<void> _changeRole(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final bloc = context.read<StaffBloc>();
    Navigator.of(context).pop();

    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        backgroundColor: colors.surfaceContainerHighest,
        title: Text(l10n.staffChangeRole, style: TextStyle(color: colors.onSurface)),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop('owner'),
            child: Row(
              children: [
                Text(l10n.staffRoleOwner, style: TextStyle(color: colors.onSurface)),
                if (artist.role == 'owner') ...[
                  const Spacer(),
                  Icon(Icons.check_rounded, color: colors.secondary, size: 20),
                ],
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop('artist'),
            child: Row(
              children: [
                Text(l10n.staffRoleArtist, style: TextStyle(color: colors.onSurface)),
                if (artist.role == 'artist') ...[
                  const Spacer(),
                  Icon(Icons.check_rounded, color: colors.secondary, size: 20),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (selected != null && selected != artist.role && artist.id != null) {
      bloc.add(UpdateArtistRole(id: artist.id!, role: selected));
    }
  }

  Future<void> _confirmRemove(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final bloc = context.read<StaffBloc>();
    Navigator.of(context).pop();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surfaceContainerHighest,
        title: Text(l10n.staffRemoveConfirmTitle,
            style: TextStyle(color: colors.onSurface)),
        content: Text(
          l10n.staffRemoveConfirmMessage(artist.name),
          style: TextStyle(color: colors.onSurfaceAt(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel, style: TextStyle(color: colors.onSurfaceAt(0.7))),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.staffRemoveArtist, style: TextStyle(color: colors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true && artist.id != null) {
      bloc.add(RemoveArtist(artist.id!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      // Material(transparency) so the ListTiles' ink splashes paint above
      // the decorated Container (guideline checklist item 9).
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Working hours: owner can edit anyone's, non-owners only reach
            // this sheet for their own row (server-side RLS matches: the
            // artists_update_own policy allows self-service working_hours).
            ListTile(
              leading: Icon(Icons.schedule_rounded, color: colors.primary),
              title: Text(l10n.staffEditWorkingHours,
                  style: TextStyle(color: colors.onSurface)),
              onTap: () => _editWorkingHours(context),
            ),
            // Not shown for the studio's only owner: the only change on offer
            // would be a demotion, which locks the studio out for good.
            if (isOwner && !isLastOwner)
              ListTile(
                leading: Icon(Icons.swap_horiz_rounded, color: colors.primary),
                title: Text(l10n.staffChangeRole, style: TextStyle(color: colors.onSurface)),
                onTap: () => _changeRole(context),
              ),
            // Yalnızca sahibe gösteriliyor; sunucu tarafında da RPC aynı
            // kontrolü yapıyor, bu yalnızca arayüz tarafı.
            if (isOwner)
              ListTile(
                leading: Icon(Icons.percent_rounded, color: colors.primary),
                title: Text(l10n.staffSetCommission,
                    style: TextStyle(color: colors.onSurface)),
                subtitle: Text(
                  '${l10n.staffCommission}: %${artist.commissionRate.toStringAsFixed(0)}',
                  style: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 12),
                ),
                onTap: () => _editCommission(context),
              ),
            if (isOwner && !isSelf)
              ListTile(
                leading: Icon(Icons.person_remove_outlined, color: colors.error),
                title: Text(l10n.staffRemoveArtist, style: TextStyle(color: colors.error)),
                onTap: () => _confirmRemove(context),
              ),
          ],
        ),
        ),
      ),
    );
  }
}

class _InviteArtistDialog extends StatefulWidget {
  const _InviteArtistDialog();

  @override
  State<_InviteArtistDialog> createState() => _InviteArtistDialogState();
}

class _InviteArtistDialogState extends State<_InviteArtistDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<StaffBloc>().add(InviteArtist(
            email: _emailController.text.trim(),
            name: _nameController.text.trim(),
          ));
      final l10n = AppLocalizations.of(context)!;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.staffInviteSent),
          backgroundColor: colors.primary,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      backgroundColor: colors.surfaceContainerHighest,
      title: Text(l10n.staffInviteArtist, style: TextStyle(color: colors.onSurface)),
      content: Form(
        key: _formKey,
        // AlertDialog does not scroll its content, and the name field is
        // autofocus — so the keyboard is up the moment this opens. Same
        // shape as the service editor, which lost its last field this way.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                style: TextStyle(color: colors.onSurface),
                decoration: InputDecoration(
                  labelText: l10n.staffArtistName,
                  labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                  filled: true,
                  fillColor: colors.onSurfaceAt(0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? l10n.validationArtistNameRequired
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: colors.onSurface),
                decoration: InputDecoration(
                  labelText: l10n.staffArtistEmail,
                  labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                  filled: true,
                  fillColor: colors.onSurfaceAt(0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? l10n.validationArtistEmailRequired
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel, style: TextStyle(color: colors.onSurfaceAt(0.7))),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(l10n.save, style: TextStyle(color: colors.primary)),
        ),
      ],
    );
  }
}

class _WorkingHoursDialog extends StatefulWidget {
  final ArtistModel artist;

  const _WorkingHoursDialog({required this.artist});

  @override
  State<_WorkingHoursDialog> createState() => _WorkingHoursDialogState();
}

class _WorkingHoursDialogState extends State<_WorkingHoursDialog> {
  late final Map<String, bool> _enabled;
  late final Map<String, TimeOfDay> _start;
  late final Map<String, TimeOfDay> _end;

  @override
  void initState() {
    super.initState();
    _enabled = {};
    _start = {};
    _end = {};
    for (final day in _kDayOrder) {
      final entry = widget.artist.workingHours[day] as Map<String, dynamic>?;
      _enabled[day] = entry?['enabled'] == true;
      _start[day] = _parseTime(entry?['start'] as String?) ?? const TimeOfDay(hour: 9, minute: 0);
      _end[day] = _parseTime(entry?['end'] as String?) ?? const TimeOfDay(hour: 18, minute: 0);
    }
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    return TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _pickTime(String day, {required bool isStart}) async {
    final initial = isStart ? _start[day]! : _end[day]!;
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start[day] = picked;
        } else {
          _end[day] = picked;
        }
      });
    }
  }

  void _save() {
    final result = <String, dynamic>{};
    for (final day in _kDayOrder) {
      result[day] = {
        'enabled': _enabled[day],
        'start': _formatTime(_start[day]!),
        'end': _formatTime(_end[day]!),
      };
    }
    Navigator.of(context).pop(result);
  }

  String _dayLabel(AppLocalizations l10n, String day) {
    return switch (day) {
      'mon' => l10n.staffDayMon,
      'tue' => l10n.staffDayTue,
      'wed' => l10n.staffDayWed,
      'thu' => l10n.staffDayThu,
      'fri' => l10n.staffDayFri,
      'sat' => l10n.staffDaySat,
      _ => l10n.staffDaySun,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      backgroundColor: colors.surfaceContainerHighest,
      title: Text(l10n.staffEditWorkingHours, style: TextStyle(color: colors.onSurface)),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: _kDayOrder.map((day) {
              final enabled = _enabled[day] ?? false;
              return Material(
                type: MaterialType.transparency,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: enabled,
                      activeThumbColor: colors.primary,
                      title: Text(_dayLabel(l10n, day),
                          style: TextStyle(color: colors.onSurface)),
                      onChanged: (val) => setState(() => _enabled[day] = val),
                    ),
                    if (enabled)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _pickTime(day, isStart: true),
                                child: Text(_formatTime(_start[day]!)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('–', style: TextStyle(color: colors.onSurfaceAt(0.5))),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _pickTime(day, isStart: false),
                                child: Text(_formatTime(_end[day]!)),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel, style: TextStyle(color: colors.onSurfaceAt(0.7))),
        ),
        TextButton(
          onPressed: _save,
          child: Text(l10n.save, style: TextStyle(color: colors.primary)),
        ),
      ],
    );
  }
}

class _CommissionDialog extends StatefulWidget {
  final ArtistModel artist;

  const _CommissionDialog({required this.artist});

  @override
  State<_CommissionDialog> createState() => _CommissionDialogState();
}

class _CommissionDialogState extends State<_CommissionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.artist.commissionRate.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? _parse() {
    // Virgüllü giriş Türkçe klavyenin varsayılanı.
    final raw = _controller.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || value < 0 || value > 100) return null;
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.staffSetCommission),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: InputDecoration(
            labelText: l10n.staffCommissionRate,
            suffixText: '%',
          ),
          validator: (_) =>
              _parse() == null ? l10n.validationCommissionInvalid : null,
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
            Navigator.of(context).pop(_parse());
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
