
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../../core/services/analytics_service.dart';
import '../../../core/utils/duration_format.dart';
import '../../../core/enums/procedure.dart';
import '../../../core/widgets/section_label.dart';
import '../../../data/models/service_model.dart';
import '../../settings/bloc/service_bloc.dart';
import '../../settings/bloc/location_cubit.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/picker_field.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/artist_model.dart';
import '../../../data/models/appointment_model.dart';
import '../../../data/models/customer_model.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../customers/bloc/customer_bloc.dart';
import '../../staff/bloc/staff_bloc.dart';
import '../bloc/appointment_bloc.dart';
import '../bloc/change_request_bloc.dart';
import '../../../data/models/change_request_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../../data/models/consent_form_model.dart';
import '../../consent_forms/templates/form_templates.dart';
import '../../consent_forms/views/consent_form_screen.dart';
import '../../consent_forms/bloc/consent_form_bloc.dart';
import 'take_payment_dialog.dart';
import 'day_timeline.dart';
import 'select_inks_sheet.dart';
import '../../inventory/bloc/inventory_bloc.dart';
import '../../finance/bloc/payment_bloc.dart';
import '../../settings/bloc/studio_bloc.dart';
import '../../../core/enums/app_currency.dart';

/// Camera/gallery chooser + pick, shared by the add-appointment form and the
/// card menu. Returns resized JPEG bytes (longest edge 1600px, quality 80 —
/// image_picker does the downscaling, no extra package needed) or null when
/// the user cancels.
Future<Uint8List?> pickTattooPhoto(BuildContext context) async {
  final l10n = AppLocalizations.of(context)!;
  final colors = Theme.of(context).colorScheme;

  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: colors.onSurface),
              title: Text(l10n.takePhoto),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: colors.onSurface),
              title: Text(l10n.chooseFromGallery),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null) return null;

  final picked = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
  );
  if (picked == null) return null;
  return picked.readAsBytes();
}

/// Seçicide sunulan süreler. Randevunun mevcut süresi bunlardan biri
/// değilse (hizmetten gelen 45 dk gibi) listeye o da eklenir.
const kAppointmentDurationChoices = [30, 60, 90, 120, 180, 240, 300, 360, 480];

/// Aynı sanatçının o gün yüklü randevularından [candidate] ile zaman olarak
/// çakışanlar. Takvim ayı yüklediği için seçili günün randevuları elde var;
/// ayrı bir sorgu gerekmiyor.
List<AppointmentModel> appointmentConflicts(
  BuildContext context,
  AppointmentModel candidate,
) {
  final state = context.read<AppointmentBloc>().state;
  if (state is! AppointmentLoaded) return const [];
  return state.appointments
      .where((a) =>
          isSameDay(a.appointmentDate, candidate.appointmentDate) &&
          candidate.overlaps(a))
      .toList()
    ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
}

/// "Saat çakışıyor" uyarısı; kullanıcı "Yine de kaydet" derse true. Engel
/// değil: aynı sanatçıya bilerek üst üste kısa iş yazmak olağan.
Future<bool> confirmAppointmentConflicts(
  BuildContext context,
  List<AppointmentModel> conflicts,
) async {
  final l10n = AppLocalizations.of(context)!;
  final hm = DateFormat.Hm(Localizations.localeOf(context).toString());
  String range(AppointmentModel a) {
    final end = a.endDate;
    return end == null
        ? hm.format(a.appointmentDate)
        : '${hm.format(a.appointmentDate)}–${hm.format(end)}';
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.appointmentConflictTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.appointmentConflictBody),
          const SizedBox(height: 12),
          for (final a in conflicts)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${range(a)}  ${a.customer?.name ?? ''}'.trim(),
                style: Theme.of(dialogContext).textTheme.titleSmall,
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.appointmentConflictSaveAnyway),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// "Piercing · Heliks", "Dövme silme · 3/8. seans" — null for a tattoo.
String? procedureSummary(AppointmentModel a, AppLocalizations l10n) {
  if (a.procedure == Procedure.tattoo) return null;
  final d = a.procedureDetails;
  String? detail;
  switch (a.procedure) {
    case Procedure.piercing:
      final placement = (d['placement'] as String?)?.trim();
      detail = (placement?.isEmpty ?? true) ? null : placement;
    case Procedure.removal:
      final session = (d['session'] as num?)?.toInt();
      final total = (d['total_sessions'] as num?)?.toInt();
      if (session != null) {
        detail = total != null
            ? l10n.removalSessionOfTotal('$session', '$total')
            : l10n.removalSessionNth('$session');
      }
    case Procedure.tattoo:
      break;
  }
  final name = a.procedure.localize(l10n);
  return detail == null ? name : '$name · $detail';
}

/// Sahip olmayan personel tarih/süre/ücreti doğrudan değiştiremiyor mu?
/// Stüdyo ayarı açık ve kullanıcının sahip olmadığı biliniyorsa evet.
/// Stüdyo henüz yüklenmemişse ayar açık sayılır (veritabanı varsayılanı);
/// personel listesi yüklenmemişse hayır — rol bilinmiyor, sunucu karar verir.
bool changeNeedsApproval(BuildContext context) {
  final studio = context.read<StudioBloc>().state;
  final staff = context.read<StaffBloc>().state;
  final flag =
      studio is StudioLoaded ? studio.studio.requireChangeApproval : true;
  return flag && staff is StaffLoaded && !staff.isOwner;
}

/// [before] → [after] farkından korunan alanlar için talep; yoksa null.
ChangeRequestModel? protectedChangeRequest(
  AppointmentModel before,
  AppointmentModel after,
) {
  final changes = <String, dynamic>{};
  final previous = <String, dynamic>{};
  if (after.appointmentDate != before.appointmentDate) {
    changes[ChangeRequestModel.dateKey] =
        after.appointmentDate.toUtc().toIso8601String();
    previous[ChangeRequestModel.dateKey] =
        before.appointmentDate.toUtc().toIso8601String();
  }
  if (after.durationMinutes != before.durationMinutes) {
    changes[ChangeRequestModel.durationKey] = after.durationMinutes;
    previous[ChangeRequestModel.durationKey] = before.durationMinutes;
  }
  if (after.price != before.price) {
    changes[ChangeRequestModel.priceKey] = after.price;
    previous[ChangeRequestModel.priceKey] = before.price;
  }
  if (changes.isEmpty || before.id == null) return null;
  return ChangeRequestModel(
    appointmentId: before.id!,
    changes: changes,
    previous: previous,
  );
}

/// Randevu formunu açar: [initial] verilirse o randevuyu düzenler, yoksa
/// [date] gününe yeni randevu ekler.
void showAppointmentForm(
  BuildContext context, {
  required DateTime date,
  AppointmentModel? initial,
  String? defaultLocationId,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: context.read<AppointmentBloc>()),
        BlocProvider.value(value: context.read<CustomerBloc>()),
        BlocProvider.value(value: context.read<StaffBloc>()),
      ],
      child: _AddAppointmentForm(
        selectedDate: date,
        initial: initial,
        defaultLocationId: defaultLocationId,
      ),
    ),
  );
}

/// Kayıtlı bir randevunun süresini değiştirir; yeni süre çakışma yaratıyorsa
/// aynı uyarıyı gösterir.
Future<void> changeAppointmentDuration(
  BuildContext context,
  AppointmentModel appointment,
) async {
  if (appointment.id == null) return;
  final l10n = AppLocalizations.of(context)!;
  final bloc = context.read<AppointmentBloc>();
  final current = appointment.durationMinutes;
  final options = <int?>[
    null,
    ...{...kAppointmentDurationChoices, if (current != null) current}.toList()
      ..sort(),
  ];

  // SimpleDialog rather than a dropdown: one tap picks and closes. A
  // sentinel distinguishes "picked Not set" from "dismissed".
  const notSet = -1;
  final picked = await showDialog<int>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: Text(l10n.appointmentDuration),
      children: [
        for (final m in options)
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(m ?? notSet),
            child: Row(
              children: [
                Expanded(
                  child: Text(m == null
                      ? l10n.appointmentDurationNone
                      : formatDurationShort(m, l10n)),
                ),
                if (m == current) const Icon(Icons.check, size: 18),
              ],
            ),
          ),
      ],
    ),
  );
  if (picked == null || !context.mounted) return;
  final minutes = picked == notSet ? null : picked;
  if (minutes == current) return;

  if (minutes != null) {
    final conflicts = appointmentConflicts(
      context,
      appointment.copyWith(durationMinutes: minutes),
    );
    if (conflicts.isNotEmpty &&
        !await confirmAppointmentConflicts(context, conflicts)) {
      return;
    }
  }
  if (!context.mounted) return;
  if (changeNeedsApproval(context)) {
    context.read<ChangeRequestBloc>().add(CreateChangeRequest(ChangeRequestModel(
          appointmentId: appointment.id!,
          changes: {ChangeRequestModel.durationKey: minutes},
          previous: {ChangeRequestModel.durationKey: current},
        )));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.changeRequestSent)),
    );
    return;
  }
  bloc.add(UpdateAppointmentDuration(id: appointment.id!, minutes: minutes));
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  String? _artistFilter;

  /// Selected day as a card list or as an hour grid.
  bool _timeline = false;

  /// Branch filter; only offered with two or more active branches.
  String? _locationFilter;

  /// Null until the user swipes the calendar: the default then depends on
  /// the screen. A full month on a 667pt phone (iPhone SE) left room for a
  /// single appointment card, half of it under the FAB.
  CalendarFormat? _calendarFormat;

  @override
  void initState() {
    super.initState();
    // Ensure we trigger a load for the initial month on init
    context.read<AppointmentBloc>().add(LoadAppointments(_focusedDay));
    context.read<ChangeRequestBloc>().add(const LoadChangeRequests());
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = focusedDay;
    });
  }

  void _onPageChanged(DateTime focusedDay) {
    setState(() {
      _focusedDay = focusedDay;
    });
    context.read<AppointmentBloc>().add(LoadAppointments(focusedDay));
  }

  void _showAddAppointmentModal() => showAppointmentForm(context,
      date: _selectedDay, defaultLocationId: _locationFilter);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final shortScreen = MediaQuery.sizeOf(context).height < 700;
    final calendarFormat = _calendarFormat ??
        (shortScreen ? CalendarFormat.twoWeeks : CalendarFormat.month);

    return BlocListener<AppointmentBloc, AppointmentState>(
      listener: (context, state) {
        if (state is AppointmentError) {
          debugPrint('AppointmentError: ${state.message}');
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
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(l10n.appointments)),
        body: BlocBuilder<AppointmentBloc, AppointmentState>(
          builder: (context, state) {
            List<AppointmentModel> allAppointments = [];
            bool isLoading = state is AppointmentLoading;

            if (state is AppointmentLoaded) {
              allAppointments = state.appointments;
            }

            final locations = context.watch<LocationCubit>().state;
            // A filter left over from when there were two branches would
            // otherwise hide everything once one is deactivated.
            final locationFilter =
                locations.isMultiLocation ? _locationFilter : null;
            final dayAppointments = allAppointments.where((a) {
              return isSameDay(a.appointmentDate, _selectedDay) &&
                  (_artistFilter == null || a.artistId == _artistFilter) &&
                  (locationFilter == null || a.locationId == locationFilter);
            }).toList();

            return Column(
              children: [
                // Calendar Container
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                    child: TableCalendar(
                    // Without it the header and weekday row stay English
                    // ("October 2026", "Mon") whatever the app language.
                    locale: locale.toString(),
                    focusedDay: _focusedDay,
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: _onDaySelected,
                    onPageChanged: _onPageChanged,
                    calendarFormat: calendarFormat,
                    // Vertical swipe toggles month / two weeks / week; the
                    // labels are blank because the format button is hidden.
                    availableCalendarFormats: const {
                      CalendarFormat.month: '',
                      CalendarFormat.twoWeeks: '',
                      CalendarFormat.week: '',
                    },
                    onFormatChanged: (format) =>
                        setState(() => _calendarFormat = format),
                    availableGestures: AvailableGestures.all,
                    rowHeight: 44,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: textTheme.titleMedium!,
                      leftChevronIcon: Icon(Icons.chevron_left, color: colors.onSurface),
                      rightChevronIcon: Icon(Icons.chevron_right, color: colors.onSurface),
                    ),
                    daysOfWeekHeight: 24,
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: AppTheme.sectionLabel(context),
                      weekendStyle: AppTheme.sectionLabel(context),
                    ),
                    calendarStyle: CalendarStyle(
                      defaultTextStyle: textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w500),
                      weekendTextStyle: textTheme.bodyMedium!.copyWith(color: appColors.muted),
                      outsideDaysVisible: false,
                      selectedDecoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      selectedTextStyle: textTheme.bodyMedium!.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      todayDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.onSurface),
                      ),
                      todayTextStyle: textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
                      // TableCalendar animates between these decorations;
                      // every day cell needs the same shape or it throws.
                      defaultDecoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.md)),
                      weekendDecoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.md)),
                      markerDecoration: BoxDecoration(
                        color: colors.onSurface,
                        shape: BoxShape.circle,
                      ),
                      markerSize: 4,
                      markersMaxCount: 3,
                    ),
                    eventLoader: (day) {
                      return allAppointments
                          .where((a) => isSameDay(a.appointmentDate, day))
                          .toList();
                    },
                  ),
                  ),
                ),
                const SizedBox(height: 12),
                // Header for Day's Appointments
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SectionLabel(DateFormat.yMMMMEEEEd(locale.toString())
                              .format(_selectedDay)),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLoading)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: _timeline ? l10n.calendarListView : l10n.calendarTimelineView,
                            icon: Icon(_timeline
                                ? Icons.view_agenda_outlined
                                : Icons.view_timeline_outlined),
                            onPressed: () => setState(() => _timeline = !_timeline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (locations.isMultiLocation)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SizedBox(
                      height: 36,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(l10n.locationAll),
                              selected: locationFilter == null,
                              onSelected: (_) =>
                                  setState(() => _locationFilter = null),
                            ),
                          ),
                          for (final l in locations.active)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(l.name),
                                selected: locationFilter == l.id,
                                onSelected: (_) =>
                                    setState(() => _locationFilter = l.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                // Artist filter chips
                BlocBuilder<StaffBloc, StaffState>(
                  builder: (context, staffState) {
                    final artists =
                        staffState is StaffLoaded ? staffState.artists : const [];
                    if (artists.length < 2) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SizedBox(
                        height: 36,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          scrollDirection: Axis.horizontal,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(l10n.filterAllArtists),
                                selected: _artistFilter == null,
                                onSelected: (_) =>
                                    setState(() => _artistFilter = null),
                              ),
                            ),
                            for (final artist in artists)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(artist.name),
                                  selected: _artistFilter == artist.id,
                                  onSelected: (_) => setState(
                                      () => _artistFilter = artist.id),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                // Appointments List — pull-to-refresh reloads the focused
                // month so status changes made on another device show up.
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      final bloc = context.read<AppointmentBloc>();
                      bloc.add(LoadAppointments(_focusedDay));
                      await bloc.stream.firstWhere(
                          (s) => s is AppointmentLoaded || s is AppointmentError);
                    },
                    child: _timeline
                        ? DayTimeline(
                            key: ValueKey(_selectedDay),
                            day: _selectedDay,
                            appointments: dayAppointments,
                            titleFor: (a) => a.customer?.name ?? '',
                            onTap: (a) =>
                                _AppointmentCard(appointment: a)._showDetail(context),
                          )
                        : dayAppointments.isEmpty
                        ? LayoutBuilder(
                            builder: (context, constraints) => ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: constraints.maxHeight,
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.event_note_outlined, size: 40, color: appColors.faint),
                                        const SizedBox(height: 12),
                                        Text(
                                          l10n.noAppointmentsToday,
                                          style: textTheme.bodyMedium?.copyWith(color: appColors.muted),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            // Bottom inset clears the FAB (~56px + 16px
                            // margin) so the last card isn't hidden behind it
                            // — real bug found in a full test run.
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                            itemCount: dayAppointments.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final appointment = dayAppointments[index];
                              return _AppointmentCard(appointment: appointment);
                            },
                          ),
                  ),
                ),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'calendar_fab',
          onPressed: _showAddAppointmentModal,
          icon: const Icon(Icons.add),
          label: Text(l10n.addAppointment),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;

  const _AppointmentCard({required this.appointment});

  Color _getStatusColor(BuildContext context, String status) =>
      AppColors.of(context).appointmentStatus(status);

  String _getStatusText(BuildContext context, String status) {
    final l10n = AppLocalizations.of(context)!;
    switch (status) {
      case 'confirmed':
        return l10n.statusConfirmed;
      case 'cancelled':
        return l10n.statusCancelled;
      case 'completed':
        return l10n.statusCompleted;
      case 'no_show':
        return l10n.statusNoShow;
      case 'pending':
      default:
        return l10n.statusPending;
    }
  }

  /// Larger tattoo reference photo for the detail sheet — private bucket, so
  /// a short-lived signed URL is fetched (read-only display, acceptable
  /// without a bloc round-trip), tap opens it fullscreen.
  Widget _buildPhotoSection(BuildContext context, ColorScheme colors) {
    final path = appointment.photoPath;
    if (path == null) return const SizedBox.shrink();

    return FutureBuilder<String>(
      future: context.read<AppointmentRepository>().getTattooPhotoUrl(path),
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
                  child: Image.network(url, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Image.network(
              url,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 100,
                alignment: Alignment.center,
                child: Icon(Icons.broken_image_outlined, color: AppColors.of(context).faint),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Single payment badge: green "Paid" for a full payment, amber "Deposit"
  /// when only a deposit was taken, muted "Unpaid" otherwise.
  Widget _buildPaymentBadge(BuildContext context, AppLocalizations l10n) {
    final appColors = AppColors.of(context);
    final (label, color) = switch (appointment.paymentStatus) {
      'paid' => (l10n.paymentStatusPaid, appColors.success),
      'deposit' => (l10n.deposit, appColors.warning),
      'partial' => (l10n.paymentStatusPartial, appColors.warning),
      _ => (l10n.paymentStatusUnpaid, appColors.muted),
    };

    return StatusPill(
      label: label,
      color: color,
      icon: Icons.payments_outlined,
      outlined: true,
    );
  }

  ConsentFormModel? _formOfType(String dbValue) {
    for (final form in appointment.consentForms ?? const <ConsentFormModel>[]) {
      if (form.formType == dbValue) return form;
    }
    return null;
  }

  Widget _buildFormsButton(BuildContext context, AppLocalizations l10n, ColorScheme colors) {
    final filledCount = (appointment.consentForms ?? const <ConsentFormModel>[])
        .map((f) => f.formType)
        .toSet()
        .length;
    // Intake is the must-have form — keep the call-to-action emphasis until
    // it's filled, mirror the old single-button behavior.
    final intakeFilled = _formOfType(ConsentFormType.intake.dbValue) != null;

    return InkWell(
      onTap: () async {
        final template = await showModalBottomSheet<FormTemplate>(
          context: context,
          builder: (sheetContext) {
            final sheetColors = Theme.of(sheetContext).colorScheme;
            final sheetAppColors = AppColors.of(sheetContext);
            final sheetText = Theme.of(sheetContext).textTheme;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.formsSheetTitle, style: sheetText.titleLarge),
                    const SizedBox(height: 8),
                    for (final template in FormTemplate.forProcedure(appointment.procedure))
                      Builder(builder: (context) {
                        final filled =
                            _formOfType(template.type.dbValue) != null;
                        return ListTile(
                          leading: Icon(template.icon,
                              color: sheetColors.onSurface),
                          title: Text(template.title(l10n)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusPill(
                                label: filled
                                    ? l10n.formStatusFilled
                                    : l10n.formStatusNotFilled,
                                color: filled
                                    ? sheetAppColors.success
                                    : sheetAppColors.muted,
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                filled
                                    ? Icons.remove_red_eye_outlined
                                    : Icons.edit_document,
                                size: 18,
                                color: filled
                                    ? sheetAppColors.muted
                                    : sheetColors.onSurface,
                              ),
                            ],
                          ),
                          onTap: () =>
                              Navigator.of(sheetContext).pop(template),
                        );
                      }),
                  ],
                ),
              ),
            );
          },
        );
        if (template == null) return;
        if (!context.mounted) return;

        final result = await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<ConsentFormBloc>(),
              child: ConsentFormScreen(
                appointmentId: appointment.id ?? '',
                customerId: appointment.customerId,
                template: template,
                existingForm: _formOfType(template.type.dbValue),
              ),
            ),
          ),
        );
        if (result == true) {
          if (!context.mounted) return;
          context.read<AppointmentBloc>().add(LoadAppointments(appointment.appointmentDate));
        }
      },
      borderRadius: BorderRadius.circular(AppRadius.pill),
      // Solid ink until the must-have intake form exists — the one
      // call-to-action on the card; quiet outline afterwards.
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: intakeFilled ? Colors.transparent : colors.primary,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: intakeFilled ? AppColors.of(context).line : colors.primary,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              intakeFilled ? Icons.description_outlined : Icons.edit_document,
              size: 13,
              color: intakeFilled ? colors.onSurface : colors.onPrimary,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.formsChipLabel(filledCount,
                  FormTemplate.forProcedure(appointment.procedure).length),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: intakeFilled ? colors.onSurface : colors.onPrimary,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  /// Compact single chip combining status + payment (e.g. "Confirmed ·
  /// Paid") — replaces the old 3-badge Wrap that crowded the list on phone
  /// width (real test-run finding); full badges + photo + forms live in the
  /// detail sheet instead.
  Widget _buildCompactStatusChip(BuildContext context, AppLocalizations l10n) {
    final statusColor = _getStatusColor(context, appointment.status);
    final statusText = _getStatusText2(l10n, appointment.status);
    final paymentSuffix = switch (appointment.paymentStatus) {
      'paid' => ' · ${l10n.paymentStatusPaid}',
      'deposit' => ' · ${l10n.deposit}',
      'partial' => ' · ${l10n.paymentStatusPartial}',
      _ => '',
    };

    return StatusPill(label: '$statusText$paymentSuffix', color: statusColor);
  }

  // _getStatusText already takes BuildContext; this thin wrapper lets the
  // compact chip helper take just the resolved l10n instance.
  String _getStatusText2(AppLocalizations l10n, String status) {
    return switch (status) {
      'confirmed' => l10n.statusConfirmed,
      'cancelled' => l10n.statusCancelled,
      'completed' => l10n.statusCompleted,
      'no_show' => l10n.statusNoShow,
      _ => l10n.statusPending,
    };
  }

  void _showTakePayment(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<PaymentBloc>(),
        child: TakePaymentDialog(appointment: appointment),
      ),
    );
  }

  /// Hizmet, anlaşılan tutar, ödenen ve kalan. Fiyat girilmemişse tutar
  /// satırları hiç gösterilmez — sıfırlar "borç yok" gibi okunurdu.
  List<Widget> _buildMoneySection(
      BuildContext context, AppLocalizations l10n, ColorScheme colors) {
    final studioState = context.watch<StudioBloc>().state;
    final currency = studioState is StudioLoaded
        ? studioState.studio.currency
        : AppCurrency.tryLira;
    final formatter = NumberFormat.currency(
      locale: currency.formatLocale,
      symbol: currency.symbol,
    );

    final serviceState = context.watch<ServiceBloc>().state;
    final serviceName = serviceState is ServiceLoaded
        ? serviceState.services
            .where((service) => service.id == appointment.serviceId)
            .firstOrNull
            ?.name
        : null;

    final textTheme = Theme.of(context).textTheme;
    final appColors = AppColors.of(context);
    Widget row(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: textTheme.bodyMedium?.copyWith(color: appColors.muted)),
              ),
              const SizedBox(width: 12),
              Text(value,
                  style: textTheme.titleSmall?.copyWith(color: color)),
            ],
          ),
        );

    final price = appointment.price;
    final paid = appointment.paidTotal;
    final due = appointment.balanceDue;

    // İşleme özgü bilgiler: piercing bölgesi ve takısı, silme seansı ve
    // lazer ayarı.
    final d = appointment.procedureDetails;
    String? text(String key) {
      final v = d[key]?.toString().trim();
      return (v == null || v.isEmpty) ? null : v;
    }
    final procedureRows = <Widget>[
      if (appointment.procedure != Procedure.tattoo)
        row(l10n.procedureLabel, appointment.procedure.localize(l10n)),
      if (appointment.procedure == Procedure.piercing) ...[
        if (text('placement') case final v?) row(l10n.piercingPlacement, v),
        if (text('jewelry') case final v?) row(l10n.piercingJewelry, v),
      ],
      if (appointment.procedure == Procedure.removal) ...[
        if (text('session') case final v?)
          row(l10n.removalSession,
              text('total_sessions') == null ? v : '$v / ${text('total_sessions')}'),
        if (text('laser') case final v?) row(l10n.removalLaser, v),
      ],
    ];
    if (serviceName == null && price == null && procedureRows.isEmpty) {
      return const [];
    }

    return [
      const SizedBox(height: 16),
      ...procedureRows,
      if (serviceName != null) row(l10n.appointmentServiceLabel, serviceName),
      if (price != null) row(l10n.balanceTotalAgreed, formatter.format(price)),
      if (price != null && paid != null)
        row(l10n.balanceTotalPaid, formatter.format(paid)),
      if (due != null)
        due > 0
            ? row(l10n.balanceDue, formatter.format(due), color: colors.error)
            : row(l10n.balanceSettled, '', color: appColors.success),
    ];
  }

  /// Full detail: contact, complete notes, all badges, photo (tap →
  /// fullscreen), forms progress — mirrors the Inbox/Customer detail sheet
  /// skeleton (Material(transparency) per guideline checklist item 9).
  void _showDetail(BuildContext context) {
    final customer = appointment.customer;
    final services = context.read<ServiceBloc>();
    if (appointment.serviceId != null && services.state is! ServiceLoaded) {
      services.add(const LoadServices());
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext)!;
        final colors = Theme.of(sheetContext).colorScheme;
        final appColors = AppColors.of(sheetContext);
        final textTheme = Theme.of(sheetContext).textTheme;
        final hm = DateFormat.Hm(Localizations.localeOf(sheetContext).toString());
        final end = appointment.endDate;
        final timeStr = end == null
            ? hm.format(appointment.appointmentDate)
            : '${hm.format(appointment.appointmentDate)}–${hm.format(end)}'
                ' · ${formatDurationShort(appointment.durationMinutes!, l10n)}';

        return Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          child: SafeArea(
            top: false,
            child: ListView(
              shrinkWrap: true,
              children: [
                  SectionLabel(l10n.appointmentDetail),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: appColors.tile,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Text(timeStr, style: textTheme.titleSmall),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          customer?.name ?? 'Unknown Customer',
                          style: textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  if (customer?.phone != null || customer?.email != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      [customer?.phone, customer?.email]
                          .where((e) => e != null && e.isNotEmpty)
                          .join(' • '),
                      style: textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusPill(
                        label: _getStatusText(sheetContext, appointment.status),
                        color: _getStatusColor(sheetContext, appointment.status),
                      ),
                      _buildPaymentBadge(sheetContext, l10n),
                      _buildFormsButton(sheetContext, l10n, colors),
                    ],
                  ),
                  ..._buildMoneySection(sheetContext, l10n, colors),
                  const SizedBox(height: 16),
                  // Ödeme Al'ın kartın ⋮ menüsü dışındaki yolu: küçük
                  // ekranda tek randevunun ⋮ simgesi "Randevu Ekle"
                  // düğmesinin altında kalıyordu.
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _showTakePayment(context);
                      },
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(l10n.takePayment),
                    ),
                  ),
                  if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(l10n.notes, style: textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(appointment.notes!, style: textTheme.bodyLarge),
                  ],
                  if (appointment.photoPath != null) ...[
                    const SizedBox(height: 20),
                    Text(l10n.appointmentPhoto, style: textTheme.bodySmall),
                    const SizedBox(height: 8),
                    _buildPhotoSection(sheetContext, colors),
                  ],
              ],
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
    final timeStr = DateFormat.Hm(Localizations.localeOf(context).toString()).format(appointment.appointmentDate);
    final customerName = appointment.customer?.name ?? 'Unknown Customer';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
      onTap: () => _showDetail(context),
      child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time Block
          Container(
            width: 56,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(vertical: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: appColors.tile,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(timeStr, style: textTheme.titleSmall),
                if (appointment.endDate != null)
                  Text(
                    DateFormat.Hm(Localizations.localeOf(context).toString())
                        .format(appointment.endDate!),
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Info Block
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        customerName,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    if (appointment.photoPath != null) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.photo_camera_outlined,
                          size: 16, color: appColors.muted),
                    ],
                  ],
                ),
                if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    appointment.notes!,
                    style: textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                _buildCompactStatusChip(context, l10n),
                if (context.select<LocationCubit, String?>((c) =>
                        c.state.isMultiLocation
                            ? c.state.nameOf(appointment.locationId)
                            : null)
                    case final branch?) ...[
                  const SizedBox(height: 6),
                  StatusPill(
                    label: branch,
                    color: appColors.muted,
                    icon: Icons.storefront_outlined,
                    outlined: true,
                  ),
                ],
                if (procedureSummary(appointment, l10n) case final summary?) ...[
                  const SizedBox(height: 6),
                  StatusPill(
                    label: summary,
                    color: appColors.muted,
                    icon: appointment.procedure.icon,
                    outlined: true,
                  ),
                ],
                if (context.select<ChangeRequestBloc, bool>(
                    (b) => b.state.pendingFor(appointment.id) != null)) ...[
                  const SizedBox(height: 6),
                  StatusPill(
                    label: l10n.changeRequestPendingPill,
                    color: appColors.info,
                    icon: Icons.hourglass_top_rounded,
                  ),
                ],
              ],
            ),
          ),
          // Actions Menu
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: appColors.muted),
            onSelected: (value) {
              if (value == 'delete') {
                if (appointment.id != null) {
                  context.read<AppointmentBloc>().add(DeleteAppointment(appointment.id!));
                }
              } else if (value == 'take_payment') {
                _showTakePayment(context);
              } else if (value == 'edit') {
                showAppointmentForm(context,
                    date: appointment.appointmentDate, initial: appointment);
              } else if (value == 'change_duration') {
                changeAppointmentDuration(context, appointment);
              } else if (value == 'change_photo') {
                () async {
                  final bloc = context.read<AppointmentBloc>();
                  final bytes = await pickTattooPhoto(context);
                  if (bytes != null && appointment.id != null) {
                    bloc.add(UpdateAppointmentPhoto(
                        id: appointment.id!, photoBytes: bytes));
                  }
                }();
              } else if (value == 'select_inks') {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => MultiBlocProvider(
                    providers: [
                      BlocProvider.value(value: context.read<AppointmentBloc>()),
                      BlocProvider.value(value: context.read<InventoryBloc>()),
                    ],
                    child: SelectInksSheet(appointment: appointment),
                  ),
                );
              } else {
                if (appointment.id != null) {
                  context.read<AppointmentBloc>().add(
                        UpdateAppointmentStatus(id: appointment.id!, status: value),
                      );
                }
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: 'edit',
                child: Text(l10n.appointmentEdit),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'confirmed',
                child: _statusMenuLabel(context, l10n.statusConfirmed, 'confirmed'),
              ),
              PopupMenuItem(
                value: 'pending',
                child: _statusMenuLabel(context, l10n.statusPending, 'pending'),
              ),
              PopupMenuItem(
                value: 'cancelled',
                child: _statusMenuLabel(context, l10n.statusCancelled, 'cancelled'),
              ),
              PopupMenuItem(
                value: 'completed',
                child: _statusMenuLabel(context, l10n.statusCompleted, 'completed'),
              ),
              PopupMenuItem(
                value: 'no_show',
                child: _statusMenuLabel(context, l10n.statusNoShow, 'no_show'),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'take_payment',
                child: Text(l10n.takePayment),
              ),
              PopupMenuItem(
                value: 'select_inks',
                child: Text(l10n.selectUsedInks),
              ),
              PopupMenuItem(
                value: 'change_duration',
                child: Text(l10n.appointmentChangeDuration),
              ),
              PopupMenuItem(
                value: 'change_photo',
                child: Text(
                  appointment.photoPath == null ? l10n.addPhoto : l10n.changePhoto,
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  l10n.appointmentDeleteOrCancel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.error),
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

  /// Status menu entry: a dot in the status color, then the label.
  Widget _statusMenuLabel(BuildContext context, String label, String status) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: _getStatusColor(context, status),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Text(label),
      ],
    );
  }
}

class _AddAppointmentForm extends StatefulWidget {
  final DateTime selectedDate;

  /// Düzenlenen randevu; null ise yeni randevu ekleniyor.
  final AppointmentModel? initial;

  /// Yeni randevunun şubesi: takvim bir şubeye süzülmüşse o.
  final String? defaultLocationId;

  const _AddAppointmentForm({
    required this.selectedDate,
    this.initial,
    this.defaultLocationId,
  });

  @override
  State<_AddAppointmentForm> createState() => _AddAppointmentFormState();
}

class _AddAppointmentFormState extends State<_AddAppointmentForm> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _priceController = TextEditingController();
  String? _selectedCustomerId;
  String? _selectedArtistId;
  String? _selectedServiceId;

  /// Fiyat alanına en son hizmet seçiminin yazdığı metin. Alan hâlâ bunu
  /// gösteriyorsa kullanıcı dokunmamış demektir; başka hizmet seçilince
  /// güncellenebilir.
  String? _autofilledPrice;

  /// Süre; hizmet seçimi doldurur, kullanıcı elle değiştirince
  /// [_durationTouched] sonraki hizmet seçimlerinin onu ezmesini engeller.
  int? _durationMinutes;
  bool _durationTouched = false;

  /// İşlem tipi; hizmet seçimi doldurur, elle seçilince ezilmez.
  Procedure _procedure = Procedure.tattoo;
  bool _procedureTouched = false;
  final _placementController = TextEditingController();
  final _jewelryController = TextEditingController();
  final _sessionController = TextEditingController();
  final _totalSessionsController = TextEditingController();
  final _laserController = TextEditingController();

  late DateTime _date;
  String? _locationId;

  /// Branch picked by hand, or given by a branch-filtered calendar: the
  /// artist's home branch no longer replaces it.
  late bool _locationTouched =
      widget.initial != null || widget.defaultLocationId != null;
  TimeOfDay? _selectedTime;
  Uint8List? _photoBytes;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _date = initial?.appointmentDate ?? widget.selectedDate;
    final locations = context.read<LocationCubit>().state;
    _locationId = initial != null
        ? initial.locationId
        : (widget.defaultLocationId ??
            (locations.isMultiLocation ? locations.active.first.id : null));
    if (initial != null) {
      _selectedCustomerId = initial.customerId;
      _selectedArtistId = initial.artistId;
      _selectedServiceId = initial.serviceId;
      _selectedTime = TimeOfDay.fromDateTime(initial.appointmentDate);
      _durationMinutes = initial.durationMinutes;
      // Kayıtlı süre ve tutar kullanıcının kararıdır: düzenlemede hizmet
      // değiştirilince ezilmemeli.
      _durationTouched = initial.durationMinutes != null;
      final price = initial.price;
      if (price != null) {
        _priceController.text = price == price.roundToDouble()
            ? price.toStringAsFixed(0)
            : price.toStringAsFixed(2);
      }
      _notesController.text = initial.notes ?? '';
      _procedure = initial.procedure;
      _procedureTouched = true;
      final d = initial.procedureDetails;
      _placementController.text = d['placement']?.toString() ?? '';
      _jewelryController.text = d['jewelry']?.toString() ?? '';
      _sessionController.text = d['session']?.toString() ?? '';
      _totalSessionsController.text = d['total_sessions']?.toString() ?? '';
      _laserController.text = d['laser']?.toString() ?? '';
    }
    // Ensure customers are loaded
    context.read<CustomerBloc>().add(const LoadCustomers());
    context.read<ServiceBloc>().add(const LoadServices());
  }

  @override
  void dispose() {
    _notesController.dispose();
    _priceController.dispose();
    _placementController.dispose();
    _jewelryController.dispose();
    _sessionController.dispose();
    _totalSessionsController.dispose();
    _laserController.dispose();
    super.dispose();
  }

  /// Only the fields that belong to the chosen procedure, and only filled
  /// ones: switching from piercing to tattoo drops the piercing details.
  Map<String, dynamic> _procedureDetails() {
    String? t(TextEditingController c) {
      final v = c.text.trim();
      return v.isEmpty ? null : v;
    }
    int? n(TextEditingController c) => int.tryParse(c.text.trim());
    return switch (_procedure) {
      Procedure.tattoo => const {},
      Procedure.piercing => {
          if (t(_placementController) case final v?) 'placement': v,
          if (t(_jewelryController) case final v?) 'jewelry': v,
        },
      Procedure.removal => {
          if (n(_sessionController) case final v?) 'session': v,
          if (n(_totalSessionsController) case final v?) 'total_sessions': v,
          if (t(_laserController) case final v?) 'laser': v,
        },
    };
  }

  Future<void> _pickTime() async {
    // No custom builder: showTimePicker inherits the ambient app theme
    // (AppTheme.light/dark) automatically, so it follows the user's
    // light/dark preference instead of being locked to one mode.
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.validationCustomerRequired), backgroundColor: colors.error),
      );
      return;
    }
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.validationTimeRequired), backgroundColor: colors.error),
      );
      return;
    }

    if (_formKey.currentState?.validate() ?? false) {
      final appointmentDateTime = DateTime(
        _date.year,
        _date.month,
        _date.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      final initial = widget.initial;
      final newAppointment = AppointmentModel(
        // Düzenlemede kimlik, durum ve form dışı alanlar korunur.
        id: initial?.id,
        studioId: initial?.studioId,
        photoPath: initial?.photoPath,
        customerId: _selectedCustomerId!,
        artistId: _selectedArtistId,
        appointmentDate: appointmentDateTime,
        notes: _notesController.text.trim(),
        serviceId: _selectedServiceId,
        durationMinutes: _durationMinutes,
        procedure: _procedure,
        procedureDetails: _procedureDetails(),
        locationId: _locationId,
        // Virgüllü giriş Türkçe klavyenin varsayılanı; boş bırakılırsa null
        // kalır ("henüz konuşulmadı"), 0 yazmakla aynı şey değil.
        price: double.tryParse(
          _priceController.text.trim().replaceAll(',', '.'),
        ),
        status: initial?.status ?? 'pending',
      );

      // Uyarı, engel değil: aynı sanatçıya bilerek üst üste kısa iş
      // yazmak olağan.
      final conflicts = appointmentConflicts(context, newAppointment);
      if (conflicts.isNotEmpty &&
          !await confirmAppointmentConflicts(context, conflicts)) {
        return;
      }
      if (!mounted) return;

      if (_isEdit) {
        final before = widget.initial!;
        final request = changeNeedsApproval(context)
            ? protectedChangeRequest(before, newAppointment)
            : null;
        if (request != null) {
          // Korunan alanlar talebe gider; serbest alanlar (müşteri,
          // sanatçı, hizmet, not) hemen kaydedilir.
          final free = AppointmentModel(
            id: before.id,
            studioId: before.studioId,
            photoPath: before.photoPath,
            customerId: newAppointment.customerId,
            artistId: newAppointment.artistId,
            serviceId: newAppointment.serviceId,
            notes: newAppointment.notes,
            procedure: newAppointment.procedure,
            procedureDetails: newAppointment.procedureDetails,
            locationId: newAppointment.locationId,
            appointmentDate: before.appointmentDate,
            durationMinutes: before.durationMinutes,
            price: before.price,
            status: before.status,
          );
          final freeChanged = free.customerId != before.customerId ||
              free.artistId != before.artistId ||
              free.serviceId != before.serviceId ||
              (free.notes ?? '') != (before.notes ?? '') ||
              free.procedure != before.procedure ||
              free.locationId != before.locationId ||
              free.procedureDetails.toString() != before.procedureDetails.toString();
          if (freeChanged) {
            context.read<AppointmentBloc>().add(UpdateAppointment(free));
          }
          context.read<ChangeRequestBloc>().add(CreateChangeRequest(request));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.changeRequestSent)),
          );
          Navigator.of(context).pop();
          return;
        }
        context.read<AppointmentBloc>().add(UpdateAppointment(newAppointment));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.appointmentUpdated), backgroundColor: colors.primary),
        );
        Navigator.of(context).pop();
        return;
      }

      context
          .read<AppointmentBloc>()
          .add(AddAppointment(newAppointment, photoBytes: _photoBytes));
      context
          .read<AnalyticsService>()
          .appointmentCreated(hasPrice: newAppointment.price != null);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.appointmentAdded), backgroundColor: colors.primary),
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
      // Kaydırılabilir: form çıplak bir Column'du, dolayısıyla içeriği
      // sığmadığında altı kesiliyor ve Kaydet düğmesine ulaşılamıyordu.
      // Klavye açıkken kullanılabilir yükseklik neredeyse yarıya iniyor, yani
      // bu tam da fiyat yazılırken oluyordu — ve #4 ile #5 forma iki alan
      // daha ekledi.
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Text(
              _isEdit ? l10n.appointmentEdit : l10n.addAppointment,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            SegmentedButton<Procedure>(
              segments: [
                for (final p in Procedure.values)
                  ButtonSegment(
                    value: p,
                    label: FittedBox(child: Text(p.localize(l10n))),
                  ),
              ],
              selected: {_procedure},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() {
                _procedure = s.first;
                _procedureTouched = true;
              }),
            ),
            const SizedBox(height: 20),
            // Customer Dropdown
            BlocBuilder<CustomerBloc, CustomerState>(
              builder: (context, state) {
                List<CustomerModel> customers = [];
                if (state is CustomerLoaded) {
                  customers = state.customers;
                }

                return DropdownButtonFormField<String>(
                  initialValue: _selectedCustomerId,
                  decoration: InputDecoration(
                    labelText: l10n.selectCustomer,
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: customers.map((c) {
                    return DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(c.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCustomerId = value;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),
            // Artist Dropdown (optional)
            BlocBuilder<StaffBloc, StaffState>(
              builder: (context, state) {
                final artists =
                    state is StaffLoaded ? state.artists : const <ArtistModel>[];

                return DropdownButtonFormField<String>(
                  initialValue: _selectedArtistId,
                  decoration: InputDecoration(
                    labelText: l10n.selectArtist,
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  items: artists.map((a) {
                    return DropdownMenuItem<String>(
                      value: a.id,
                      child: Text(a.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedArtistId = value;
                      // A new appointment follows the artist's home branch.
                      final home = artists
                          .where((a) => a.id == value)
                          .firstOrNull
                          ?.locationId;
                      final active = context.read<LocationCubit>().state.active;
                      if (!_locationTouched &&
                          home != null &&
                          active.any((l) => l.id == home)) {
                        _locationId = home;
                      }
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),
            // Şube: yalnız iki ya da daha fazla aktif şube varken.
            Builder(builder: (context) {
              final locations = context.watch<LocationCubit>().state;
              if (!locations.isMultiLocation) return const SizedBox.shrink();
              final ids = locations.active.map((l) => l.id).toSet();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: DropdownButtonFormField<String?>(
                  // Rebuilt when the artist's home branch fills it in.
                  key: ValueKey(_locationId),
                  // Pasife alınmış şubesi olan eski randevu: "Belirtilmedi".
                  initialValue: ids.contains(_locationId) ? _locationId : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.locationLabel,
                    prefixIcon: const Icon(Icons.storefront_outlined),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                        value: null, child: Text(l10n.locationNone)),
                    for (final l in locations.active)
                      DropdownMenuItem<String?>(value: l.id, child: Text(l.name)),
                  ],
                  onChanged: (v) => setState(() {
                    _locationId = v;
                    _locationTouched = true;
                  }),
                ),
              );
            }),
            // Tarih: düzenlemede erteleme bunun için; eklemede takvimde
            // seçili gün gelir ama buradan da değiştirilebilir.
            PickerField(
              onTap: _pickDate,
              icon: Icons.calendar_today_outlined,
              placeholder: l10n.appointmentDate,
              value: DateFormat.yMMMMEEEEd(Localizations.localeOf(context).toString())
                  .format(_date),
            ),
            const SizedBox(height: 16),
            // Time Selector
            PickerField(
              onTap: _pickTime,
              icon: Icons.access_time,
              placeholder: l10n.selectTime,
              value: _selectedTime?.format(context),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              // Keyed by the value so a service pick that fills the duration
              // is reflected — initialValue is only read once otherwise.
              key: ValueKey(_durationMinutes),
              initialValue: _durationMinutes,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.appointmentDuration,
                prefixIcon: const Icon(Icons.timelapse_outlined),
              ),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text(l10n.appointmentDurationNone),
                ),
                for (final m in {
                  ...kAppointmentDurationChoices,
                  if (_durationMinutes != null) _durationMinutes!,
                }.toList()
                  ..sort())
                  DropdownMenuItem<int?>(
                    value: m,
                    child: Text(formatDurationShort(m, l10n)),
                  ),
              ],
              onChanged: (value) => setState(() {
                _durationMinutes = value;
                _durationTouched = true;
              }),
            ),
            const SizedBox(height: 16),
            // Tattoo photo (optional) — yalnız eklerken; kayıtlı randevuda
            // menüdeki "Fotoğrafı değiştir" var.
            if (!_isEdit) PickerField(
              onTap: () async {
                final bytes = await pickTattooPhoto(context);
                if (bytes != null) setState(() => _photoBytes = bytes);
              },
              icon: Icons.add_a_photo_outlined,
              placeholder: '${l10n.appointmentPhoto} (${l10n.photoOptional})',
              value: _photoBytes == null
                  ? null
                  : '${l10n.appointmentPhoto} (${l10n.photoOptional})',
              leading: _photoBytes == null
                  ? null
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Image.memory(_photoBytes!,
                          width: 36, height: 36, fit: BoxFit.cover),
                    ),
              trailing: _photoBytes == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => setState(() => _photoBytes = null),
                    ),
            ),
            const SizedBox(height: 16),
            // Hizmet seçimi fiyatı dolduruyor; kullanıcı yine de elle
            // değiştirebiliyor (indirim, ek iş).
            BlocBuilder<ServiceBloc, ServiceState>(
              builder: (context, serviceState) {
                final services = serviceState is ServiceLoaded
                    ? serviceState.active
                    : const <ServiceModel>[];
                if (services.isEmpty) return const SizedBox.shrink();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedServiceId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.appointmentService,
                      prefixIcon: Icon(Icons.design_services_outlined),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(l10n.appointmentServiceNone),
                      ),
                      ...services.map(
                        (service) => DropdownMenuItem<String?>(
                          value: service.id,
                          child: Text(service.name,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedServiceId = value);
                      final picked = services
                          .where((service) => service.id == value)
                          .firstOrNull;
                      // Alan boşsa ya da içindeki tutarı bir önceki hizmet
                      // doldurduysa yeni hizmetin fiyatı yazılır. Kullanıcının
                      // elle girdiği tutar hizmet değişiminde ezilmez.
                      final current = _priceController.text.trim();
                      if (current.isEmpty || current == _autofilledPrice) {
                        final price = picked?.price;
                        final next = price == null
                            ? ''
                            : price == price.roundToDouble()
                                ? price.toStringAsFixed(0)
                                : price.toStringAsFixed(2);
                        _priceController.text = next;
                        _autofilledPrice = next.isEmpty ? null : next;
                      }
                      // Süre de aynı kuralla: elle seçilmişse ezilmez.
                      if (!_durationTouched && picked?.durationMinutes != null) {
                        setState(() => _durationMinutes = picked!.durationMinutes);
                      }
                      // İşlem tipi de: piercing hizmeti seçildiyse randevu
                      // piercing olur.
                      if (!_procedureTouched && picked != null) {
                        setState(() => _procedure = picked.procedure);
                      }
                    },
                  ),
                );
              },
            ),
            // Anlaşılan tutar: borç/alacak görünümünün kaynağı.
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: InputDecoration(
                labelText: l10n.appointmentPriceOptional,
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (value) {
                final raw = value?.trim().replaceAll(',', '.') ?? '';
                if (raw.isEmpty) return null;
                final parsed = double.tryParse(raw);
                if (parsed == null || parsed < 0) {
                  return l10n.validationAmountInvalid;
                }
                return null;
              },
            ),
            if (_procedure == Procedure.piercing) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _placementController,
                decoration: InputDecoration(
                  labelText: l10n.piercingPlacement,
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _jewelryController,
                decoration: InputDecoration(
                  labelText: l10n.piercingJewelry,
                  prefixIcon: const Icon(Icons.diamond_outlined),
                ),
              ),
            ],
            if (_procedure == Procedure.removal) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _sessionController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l10n.removalSession),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _totalSessionsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l10n.removalTotalSessions),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _laserController,
                decoration: InputDecoration(
                  labelText: l10n.removalLaser,
                  prefixIcon: const Icon(Icons.flare_outlined),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Notes Text Field
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.notes,
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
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
}
