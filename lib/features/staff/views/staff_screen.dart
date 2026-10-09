import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/grouped_tile.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/utils/turkish_case.dart';
import '../../../core/utils/pay_label.dart';
import '../../../core/enums/app_currency.dart';
import '../../settings/bloc/location_cubit.dart';
import '../../settings/bloc/studio_bloc.dart';
import 'package:intl/intl.dart';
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
                    isEmailWarning ? AppColors.of(context).warning : colors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: SizedBox(
          height: 46,
          child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: l10n.searchStaff,
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ),
        body: BlocBuilder<StaffBloc, StaffState>(
          builder: (context, state) {
            if (state is StaffLoading || state is StaffInitial) {
              return const Center(child: CircularProgressIndicator());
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
                          size: 48, color: AppColors.of(context).faint),
                      const SizedBox(height: 16),
                      Text(
                        l10n.staffEmptyState,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.of(context).muted),
                      ),
                    ],
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Bottom inset clears the FAB (owner-only, but the same
                  // gap existed) so the last card isn't hidden behind it.
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  // Owner: the approval setting sits above the list.
                  itemCount: state.artists.length + (state.isOwner ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (state.isOwner && i == 0) return const _ApprovalSetting();
                    final index = state.isOwner ? i - 1 : i;
                    final artist = state.artists[index];
                    return _ArtistCard(
                      first: index == 0,
                      last: index == state.artists.length - 1,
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
              icon: const Icon(Icons.person_add_alt_rounded),
              label: Text(l10n.staffInviteArtist),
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

  final bool first;
  final bool last;

  const _ArtistCard({
    required this.first,
    required this.last,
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
    final locations = context.read<LocationCubit>();
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: bloc),
          BlocProvider.value(value: locations),
        ],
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

    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hours = _workingHoursSummary(l10n);
    final locations = context.watch<LocationCubit>().state;
    final branch =
        locations.isMultiLocation ? locations.nameOf(artist.locationId) : null;

    return GroupedTile(
      first: first,
      last: last,
      onTap: canOpen ? () => _showActions(context) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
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
                artist.name.isNotEmpty
                    ? toUpperCaseForLocale(
                        artist.name[0], Localizations.localeOf(context))
                    : '?',
                style: textTheme.titleSmall,
              ),
            ),
            const SizedBox(width: 12),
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
                          style: textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusPill(
                        label: artist.isOwner
                            ? l10n.staffRoleOwner
                            : l10n.staffRoleArtist,
                        color: artist.isOwner ? colors.onSurface : appColors.muted,
                      ),
                      if (artist.isInvited) ...[
                        const SizedBox(width: 6),
                        StatusPill(
                          label: l10n.staffStatusInvited,
                          color: appColors.warning,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    // "Kadıköy", not "Kadıköy · —", without working hours.
                    branch == null
                        ? hours
                        : hours == '—'
                            ? branch
                            : '$branch · $hours',
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (canOpen)
              Icon(Icons.chevron_right_rounded, color: appColors.faint),
          ],
        ),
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

    final result = await showDialog<(double, double)>(
      context: context,
      builder: (_) => _PayDialog(artist: artist),
    );

    if (result == null || artist.id == null) return;
    bloc.add(UpdateArtistPay(id: artist.id!, rate: result.$1, salary: result.$2));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.staffPayUpdated)));
  }

  Future<void> _editLocation(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final bloc = context.read<StaffBloc>();
    final locations = context.read<LocationCubit>().state;
    Navigator.of(context).pop();

    // Wrapped so "not set" can be told apart from a dismissed dialog.
    final picked = await showDialog<(String?,)>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.staffHomeLocation),
        children: [
          for (final (id, name) in [
            (null, l10n.locationNone),
            for (final l in locations.active) (l.id, l.name),
          ])
            ListTile(
              title: Text(name),
              trailing: artist.locationId == id
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(dialogContext).pop((id,)),
            ),
        ],
      ),
    );
    if (picked == null || artist.id == null || picked.$1 == artist.locationId) {
      return;
    }
    bloc.add(UpdateArtistLocation(id: artist.id!, locationId: picked.$1));
  }

  Future<void> _changeRole(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final bloc = context.read<StaffBloc>();
    Navigator.of(context).pop();

    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.staffChangeRole),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop('owner'),
            child: Row(
              children: [
                Text(l10n.staffRoleOwner),
                if (artist.role == 'owner') ...[
                  const Spacer(),
                  Icon(Icons.check_rounded, color: colors.onSurface, size: 20),
                ],
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop('artist'),
            child: Row(
              children: [
                Text(l10n.staffRoleArtist),
                if (artist.role == 'artist') ...[
                  const Spacer(),
                  Icon(Icons.check_rounded, color: colors.onSurface, size: 20),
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
        title: Text(l10n.staffRemoveConfirmTitle),
        content: Text(
          l10n.staffRemoveConfirmMessage(artist.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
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
              title: Text(l10n.staffEditWorkingHours),
              onTap: () => _editWorkingHours(context),
            ),
            // Not shown for the studio's only owner: the only change on offer
            // would be a demotion, which locks the studio out for good.
            if (isOwner && !isLastOwner)
              ListTile(
                leading: Icon(Icons.swap_horiz_rounded, color: colors.primary),
                title: Text(l10n.staffChangeRole),
                onTap: () => _changeRole(context),
              ),
            // Yalnızca sahibe gösteriliyor; sunucu tarafında da RPC aynı
            // kontrolü yapıyor, bu yalnızca arayüz tarafı.
            if (isOwner)
              ListTile(
                leading: Icon(Icons.handshake_outlined, color: colors.primary),
                title: Text(l10n.staffSetPay),
                subtitle: Text(
                  payLabel(artist, l10n, _wholeMoney(context)),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => _editCommission(context),
              ),
            if (isOwner && context.watch<LocationCubit>().state.isMultiLocation)
              ListTile(
                leading: Icon(Icons.storefront_outlined, color: colors.primary),
                title: Text(l10n.staffHomeLocation),
                subtitle: Text(
                  context.watch<LocationCubit>().state.nameOf(artist.locationId) ??
                      l10n.locationNone,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => _editLocation(context),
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

    return AlertDialog(
      title: Text(l10n.staffInviteArtist),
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
                decoration: InputDecoration(
                  labelText: l10n.staffArtistName,
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? l10n.validationArtistNameRequired
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: l10n.staffArtistEmail,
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
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(l10n.save),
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
      title: Text(l10n.staffEditWorkingHours),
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
                      title: Text(_dayLabel(l10n, day)),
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
                            Text('–', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.of(context).muted)),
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
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// Pay settings: type (commission / fixed / fixed + bonus), the rate and
/// the monthly fixed amount. Pops with (rate, salary); a fixed-only artist
/// gets rate 0, a commission-only one salary 0.
class _PayDialog extends StatefulWidget {
  final ArtistModel artist;

  const _PayDialog({required this.artist});

  @override
  State<_PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends State<_PayDialog> {
  final _formKey = GlobalKey<FormState>();
  late PayType _type;
  late final TextEditingController _rate;
  late final TextEditingController _salary;

  @override
  void initState() {
    super.initState();
    _type = widget.artist.payType;
    _rate = TextEditingController(
      text: widget.artist.commissionRate.toStringAsFixed(0),
    );
    final salary = widget.artist.monthlySalary ?? 0;
    _salary = TextEditingController(
      text: salary == 0 ? '' : salary.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _rate.dispose();
    _salary.dispose();
    super.dispose();
  }

  bool get _hasRate => _type != PayType.fixed;
  bool get _hasSalary => _type != PayType.commission;

  // Virgüllü giriş Türkçe klavyenin varsayılanı.
  double? _parseRate() {
    final v = double.tryParse(_rate.text.trim().replaceAll(',', '.'));
    if (v == null || v < 0 || v > 100) return null;
    return v;
  }

  double? _parseSalary() {
    final v = double.tryParse(
        _salary.text.trim().replaceAll('.', '').replaceAll(',', '.'));
    if (v == null || v <= 0) return null;
    return v;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.staffSetPay),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<PayType>(
                segments: [
                  ButtonSegment(
                    value: PayType.commission,
                    label: FittedBox(child: Text(l10n.payTypeCommission)),
                  ),
                  ButtonSegment(
                    value: PayType.fixed,
                    label: FittedBox(child: Text(l10n.payTypeFixed)),
                  ),
                  ButtonSegment(
                    value: PayType.fixedPlusCommission,
                    label: FittedBox(child: Text(l10n.payTypeFixedPlus)),
                  ),
                ],
                selected: {_type},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              if (_hasSalary) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _salary,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(labelText: l10n.staffMonthlySalary),
                  validator: (_) =>
                      _parseSalary() == null ? l10n.validationSalaryInvalid : null,
                ),
              ],
              if (_hasRate) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _rate,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(
                    labelText: _type == PayType.commission
                        ? l10n.staffCommissionRate
                        : l10n.staffBonusRate,
                    suffixText: '%',
                  ),
                  validator: (_) =>
                      _parseRate() == null ? l10n.validationCommissionInvalid : null,
                ),
              ],
              if (_hasSalary) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.staffPayFromThisMonth,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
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
            Navigator.of(context).pop((
              _hasRate ? _parseRate()! : 0.0,
              _hasSalary ? _parseSalary()! : 0.0,
            ));
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
/// Owner-only switch: whether staff need approval to change an
/// appointment's date, duration and price.
class _ApprovalSetting extends StatelessWidget {
  const _ApprovalSetting();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final studio = context.watch<StudioBloc>().state;
    if (studio is! StudioLoaded) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: SwitchListTile(
          value: studio.studio.requireChangeApproval,
          onChanged: (v) => context.read<StudioBloc>().add(SetChangeApproval(v)),
          title: Text(l10n.staffRequireApproval,
              style: Theme.of(context).textTheme.titleSmall),
          subtitle: Text(l10n.staffRequireApprovalHint,
              style: Theme.of(context).textTheme.bodySmall),
        ),
      ),
    );
  }
}

/// Studio currency without decimals, for pay labels ("Sabit ₺20.000").
NumberFormat _wholeMoney(BuildContext context) {
  final state = context.read<StudioBloc>().state;
  final currency =
      state is StudioLoaded ? state.studio.currency : AppCurrency.tryLira;
  return NumberFormat.currency(
    locale: currency.formatLocale,
    symbol: currency.symbol,
    decimalDigits: 0,
  );
}
