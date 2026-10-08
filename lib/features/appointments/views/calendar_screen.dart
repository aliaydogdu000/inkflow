
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../../core/services/analytics_service.dart';
import '../../../data/models/service_model.dart';
import '../../settings/bloc/service_bloc.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/appointment_model.dart';
import '../../../data/models/customer_model.dart';
import '../../../data/repositories/appointment_repository.dart';
import '../../customers/bloc/customer_bloc.dart';
import '../../staff/bloc/staff_bloc.dart';
import '../bloc/appointment_bloc.dart';
import '../../../l10n/app_localizations.dart';
import '../../../data/models/consent_form_model.dart';
import '../../consent_forms/templates/form_templates.dart';
import '../../consent_forms/views/consent_form_screen.dart';
import '../../consent_forms/bloc/consent_form_bloc.dart';
import 'take_payment_dialog.dart';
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
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.photo_camera_outlined, color: colors.primary),
                title: Text(l10n.takePhoto, style: TextStyle(color: colors.onSurface)),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
              ),
              ListTile(
                leading: Icon(Icons.photo_library_outlined, color: colors.primary),
                title: Text(l10n.chooseFromGallery, style: TextStyle(color: colors.onSurface)),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
              ),
            ],
          ),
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

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  String? _artistFilter;

  @override
  void initState() {
    super.initState();
    // Ensure we trigger a load for the initial month on init
    context.read<AppointmentBloc>().add(LoadAppointments(_focusedDay));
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

  void _showAddAppointmentModal() {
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
        child: _AddAppointmentForm(selectedDate: _selectedDay),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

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
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            l10n.appointments,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: BlocBuilder<AppointmentBloc, AppointmentState>(
          builder: (context, state) {
            List<AppointmentModel> allAppointments = [];
            bool isLoading = state is AppointmentLoading;

            if (state is AppointmentLoaded) {
              allAppointments = state.appointments;
            }

            final dayAppointments = allAppointments.where((a) {
              return isSameDay(a.appointmentDate, _selectedDay) &&
                  (_artistFilter == null || a.artistId == _artistFilter);
            }).toList();

            return Column(
              children: [
                // Calendar Container
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.onSurfaceAt(0.03),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: colors.onSurfaceAt(0.05)),
                  ),
                  child: TableCalendar(
                    // Without it the header and weekday row stay English
                    // ("October 2026", "Mon") whatever the app language.
                    locale: Localizations.localeOf(context).toString(),
                    focusedDay: _focusedDay,
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: _onDaySelected,
                    onPageChanged: _onPageChanged,
                    calendarFormat: CalendarFormat.month,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(color: colors.onSurface, fontSize: 16, fontWeight: FontWeight.bold),
                      leftChevronIcon: Icon(Icons.chevron_left, color: colors.onSurfaceAt(0.7)),
                      rightChevronIcon: Icon(Icons.chevron_right, color: colors.onSurfaceAt(0.7)),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: TextStyle(color: colors.onSurfaceAt(0.6), fontSize: 13),
                      weekendStyle: TextStyle(color: colors.primary, fontSize: 13),
                    ),
                    calendarStyle: CalendarStyle(
                      defaultTextStyle: TextStyle(color: colors.onSurface),
                      weekendTextStyle: TextStyle(color: colors.primary),
                      outsideDaysVisible: false,
                      selectedDecoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                      ),
                      todayDecoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: BoxDecoration(
                        color: colors.secondary,
                        shape: BoxShape.circle,
                      ),
                      markersMaxCount: 4,
                    ),
                    eventLoader: (day) {
                      return allAppointments
                          .where((a) => isSameDay(a.appointmentDate, day))
                          .toList();
                    },
                  ),
                ),
                const SizedBox(height: 12),
                // Header for Day's Appointments
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(_selectedDay),
                        style: TextStyle(color: colors.onSurfaceAt(0.7), fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      if (isLoading)
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: colors.primary, strokeWidth: 2),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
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
                                selectedColor: colors.primary.withValues(alpha: 0.2),
                                labelStyle: TextStyle(
                                  color: _artistFilter == null
                                      ? colors.primary
                                      : colors.onSurfaceAt(0.7),
                                ),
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
                                  selectedColor:
                                      colors.primary.withValues(alpha: 0.2),
                                  labelStyle: TextStyle(
                                    color: _artistFilter == artist.id
                                        ? colors.primary
                                        : colors.onSurfaceAt(0.7),
                                  ),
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
                    child: dayAppointments.isEmpty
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
                                        Icon(Icons.event_note, size: 48, color: colors.onSurfaceAt(0.15)),
                                        const SizedBox(height: 12),
                                        Text(
                                          l10n.noAppointmentsToday,
                                          style: TextStyle(color: colors.onSurfaceAt(0.4), fontSize: 14),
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
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                            itemCount: dayAppointments.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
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
          backgroundColor: colors.primary,
          icon: Icon(Icons.add, color: colors.onPrimary),
          label: Text(
            l10n.addAppointment,
            style: TextStyle(color: colors.onPrimary, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;

  const _AppointmentCard({required this.appointment});

  Color _getStatusColor(ColorScheme colors, String status) {
    switch (status) {
      case 'confirmed':
        return colors.secondary;
      case 'cancelled':
        return colors.error;
      case 'completed':
        return colors.tertiary;
      case 'no_show':
        return const Color(0xFF9575CD);
      case 'pending':
      default:
        return const Color(0xFFFFB74D);
    }
  }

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
              color: colors.onSurfaceAt(0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: CircularProgressIndicator(color: colors.primary, strokeWidth: 2),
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
                  child: Image.network(url, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              url,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 100,
                alignment: Alignment.center,
                child: Icon(Icons.broken_image, color: colors.onSurfaceAt(0.4)),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Single payment badge: green "Paid" for a full payment, amber "Deposit"
  /// when only a deposit was taken, muted "Unpaid" otherwise.
  Widget _buildPaymentBadge(AppLocalizations l10n, ColorScheme colors) {
    final (label, color) = switch (appointment.paymentStatus) {
      'paid' => (l10n.paymentStatusPaid, colors.secondary),
      'deposit' => (l10n.deposit, const Color(0xFFFFB74D)),
      'partial' => (l10n.paymentStatusPartial, const Color(0xFFFFB74D)),
      _ => (l10n.paymentStatusUnpaid, colors.onSurfaceAt(0.4)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.payments_outlined, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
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
          backgroundColor: Colors.transparent,
          builder: (sheetContext) {
            final sheetColors = Theme.of(sheetContext).colorScheme;
            return Container(
              decoration: BoxDecoration(
                color: sheetColors.surfaceContainerHighest,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
              // Material(transparency) so the ListTiles' ink splashes paint
              // above the decorated Container (guideline checklist item 9).
              child: Material(
                type: MaterialType.transparency,
                child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.formsSheetTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: sheetColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final template in FormTemplate.all)
                      Builder(builder: (context) {
                        final filled =
                            _formOfType(template.type.dbValue) != null;
                        return ListTile(
                          leading: Icon(template.icon,
                              color: sheetColors.primary),
                          title: Text(template.title(l10n),
                              style:
                                  TextStyle(color: sheetColors.onSurface)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                filled
                                    ? l10n.formStatusFilled
                                    : l10n.formStatusNotFilled,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: filled
                                      ? sheetColors.secondary
                                      : sheetColors.onSurfaceAt(0.4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                filled
                                    ? Icons.remove_red_eye_outlined
                                    : Icons.edit_document,
                                size: 18,
                                color: filled
                                    ? sheetColors.onSurfaceAt(0.5)
                                    : sheetColors.primary,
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
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: intakeFilled ? Colors.transparent : colors.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: intakeFilled ? colors.onSurfaceAt(0.3) : colors.primary.withValues(alpha: 0.5),
              width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              intakeFilled ? Icons.description_outlined : Icons.edit_document,
              size: 12,
              color: intakeFilled ? colors.onSurfaceAt(0.7) : colors.primary,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.formsChipLabel(filledCount, FormTemplate.all.length),
              style: TextStyle(
                color: intakeFilled ? colors.onSurfaceAt(0.7) : colors.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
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
  Widget _buildCompactStatusChip(AppLocalizations l10n, ColorScheme colors) {
    final statusColor = _getStatusColor(colors, appointment.status);
    final statusText = _getStatusText2(l10n, appointment.status);
    final paymentSuffix = switch (appointment.paymentStatus) {
      'paid' => ' · ${l10n.paymentStatusPaid}',
      'deposit' => ' · ${l10n.deposit}',
      'partial' => ' · ${l10n.paymentStatusPartial}',
      _ => '',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: statusColor.withValues(alpha: 0.5), width: 1),
      ),
      child: Text(
        '$statusText$paymentSuffix',
        style: TextStyle(
          color: statusColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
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

    Widget row(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(color: colors.onSurfaceAt(0.6), fontSize: 14)),
              ),
              const SizedBox(width: 12),
              Text(value,
                  style: TextStyle(
                      color: color ?? colors.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        );

    final price = appointment.price;
    final paid = appointment.paidTotal;
    final due = appointment.balanceDue;
    if (serviceName == null && price == null) return const [];

    return [
      const SizedBox(height: 16),
      if (serviceName != null) row(l10n.appointmentServiceLabel, serviceName),
      if (price != null) row(l10n.balanceTotalAgreed, formatter.format(price)),
      if (price != null && paid != null)
        row(l10n.balanceTotalPaid, formatter.format(paid)),
      if (due != null)
        due > 0
            ? row(l10n.balanceDue, formatter.format(due), color: colors.error)
            : row(l10n.balanceSettled, '', color: colors.secondary),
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
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext)!;
        final colors = Theme.of(sheetContext).colorScheme;
        final timeStr = DateFormat.Hm(Localizations.localeOf(sheetContext).toString())
            .format(appointment.appointmentDate);

        return Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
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
                    l10n.appointmentDetail,
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold, color: colors.onSurface),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    customer?.name ?? 'Unknown Customer',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold, color: colors.onSurface),
                  ),
                  if (customer?.phone != null || customer?.email != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      [customer?.phone, customer?.email]
                          .where((e) => e != null && e.isNotEmpty)
                          .join(' • '),
                      style: TextStyle(color: colors.onSurfaceAt(0.6), fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      timeStr,
                      style: TextStyle(
                          color: colors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(colors, appointment.status).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: _getStatusColor(colors, appointment.status).withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          _getStatusText(sheetContext, appointment.status),
                          style: TextStyle(
                              color: _getStatusColor(colors, appointment.status),
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      _buildPaymentBadge(l10n, colors),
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
                    const SizedBox(height: 16),
                    Text(l10n.notes,
                        style: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(appointment.notes!,
                        style: TextStyle(color: colors.onSurface, fontSize: 15)),
                  ],
                  if (appointment.photoPath != null) ...[
                    const SizedBox(height: 16),
                    Text(l10n.appointmentPhoto,
                        style: TextStyle(color: colors.onSurfaceAt(0.5), fontSize: 12)),
                    const SizedBox(height: 8),
                    _buildPhotoSection(sheetContext, colors),
                  ],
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
    final timeStr = DateFormat.Hm(Localizations.localeOf(context).toString()).format(appointment.appointmentDate);
    final customerName = appointment.customer?.name ?? 'Unknown Customer';

    return InkWell(
      onTap: () => _showDetail(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.onSurfaceAt(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onSurfaceAt(0.06)),
      ),
      child: Row(
        children: [
          // Time Block
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              timeStr,
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 16),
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
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    if (appointment.photoPath != null) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.photo_camera_outlined,
                          size: 16, color: colors.onSurfaceAt(0.5)),
                    ],
                  ],
                ),
                if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    appointment.notes!,
                    style: TextStyle(
                      color: colors.onSurfaceAt(0.5),
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                _buildCompactStatusChip(l10n, colors),
              ],
            ),
          ),
          // Actions Menu
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: colors.onSurfaceAt(0.7)),
            onSelected: (value) {
              if (value == 'delete') {
                if (appointment.id != null) {
                  context.read<AppointmentBloc>().add(DeleteAppointment(appointment.id!));
                }
              } else if (value == 'take_payment') {
                _showTakePayment(context);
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
                  backgroundColor: Colors.transparent,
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
                value: 'confirmed',
                child: Text(l10n.statusConfirmed, style: TextStyle(color: colors.secondary)),
              ),
              PopupMenuItem(
                value: 'pending',
                child: Text(l10n.statusPending, style: const TextStyle(color: Color(0xFFFFB74D))),
              ),
              PopupMenuItem(
                value: 'cancelled',
                child: Text(l10n.statusCancelled, style: TextStyle(color: colors.onSurfaceAt(0.54))),
              ),
              PopupMenuItem(
                value: 'completed',
                child: Text(l10n.statusCompleted, style: TextStyle(color: colors.tertiary)),
              ),
              PopupMenuItem(
                value: 'no_show',
                child: Text(l10n.statusNoShow, style: const TextStyle(color: Color(0xFF9575CD))),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'take_payment',
                child: Text(l10n.takePayment, style: TextStyle(color: colors.secondary)),
              ),
              PopupMenuItem(
                value: 'select_inks',
                child: Text(l10n.selectUsedInks, style: TextStyle(color: colors.primary)),
              ),
              PopupMenuItem(
                value: 'change_photo',
                child: Text(
                  appointment.photoPath == null ? l10n.addPhoto : l10n.changePhoto,
                  style: TextStyle(color: colors.primary),
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  l10n.appointmentDeleteOrCancel,
                  style: TextStyle(color: colors.error),
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

class _AddAppointmentForm extends StatefulWidget {
  final DateTime selectedDate;

  const _AddAppointmentForm({required this.selectedDate});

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
  TimeOfDay? _selectedTime;
  Uint8List? _photoBytes;

  @override
  void initState() {
    super.initState();
    // Ensure customers are loaded
    context.read<CustomerBloc>().add(const LoadCustomers());
    context.read<ServiceBloc>().add(const LoadServices());
  }

  @override
  void dispose() {
    _notesController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    // No custom builder: showTimePicker inherits the ambient app theme
    // (AppTheme.light/dark) automatically, so it follows the user's
    // light/dark preference instead of being locked to one mode.
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _submit() {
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
        widget.selectedDate.year,
        widget.selectedDate.month,
        widget.selectedDate.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      final newAppointment = AppointmentModel(
        customerId: _selectedCustomerId!,
        artistId: _selectedArtistId,
        appointmentDate: appointmentDateTime,
        notes: _notesController.text.trim(),
        serviceId: _selectedServiceId,
        // Virgüllü giriş Türkçe klavyenin varsayılanı; boş bırakılırsa null
        // kalır ("henüz konuşulmadı"), 0 yazmakla aynı şey değil.
        price: double.tryParse(
          _priceController.text.trim().replaceAll(',', '.'),
        ),
        status: 'pending',
      );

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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
              l10n.addAppointment,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.onSurface),
            ),
            const SizedBox(height: 24),
            // Customer Dropdown
            BlocBuilder<CustomerBloc, CustomerState>(
              builder: (context, state) {
                List<CustomerModel> customers = [];
                if (state is CustomerLoaded) {
                  customers = state.customers;
                }

                return DropdownButtonFormField<String>(
                  initialValue: _selectedCustomerId,
                  dropdownColor: colors.surfaceContainerHighest,
                  style: TextStyle(color: colors.onSurface),
                  decoration: InputDecoration(
                    labelText: l10n.selectCustomer,
                    labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                    prefixIcon: Icon(Icons.person_outline, color: colors.onSurfaceAt(0.54)),
                    filled: true,
                    fillColor: colors.onSurfaceAt(0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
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
                final artists = state is StaffLoaded ? state.artists : const [];

                return DropdownButtonFormField<String>(
                  initialValue: _selectedArtistId,
                  dropdownColor: colors.surfaceContainerHighest,
                  style: TextStyle(color: colors.onSurface),
                  decoration: InputDecoration(
                    labelText: l10n.selectArtist,
                    labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                    prefixIcon: Icon(Icons.badge_outlined, color: colors.onSurfaceAt(0.54)),
                    filled: true,
                    fillColor: colors.onSurfaceAt(0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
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
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),
            // Time Selector
            InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: colors.onSurfaceAt(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time, color: colors.onSurfaceAt(0.54)),
                    const SizedBox(width: 12),
                    Text(
                      _selectedTime == null
                          ? l10n.selectTime
                          : _selectedTime!.format(context),
                      style: TextStyle(
                        color: _selectedTime == null ? colors.onSurfaceAt(0.5) : colors.onSurface,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Tattoo photo (optional)
            InkWell(
              onTap: () async {
                final bytes = await pickTattooPhoto(context);
                if (bytes != null) setState(() => _photoBytes = bytes);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.onSurfaceAt(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    if (_photoBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(_photoBytes!,
                            width: 44, height: 44, fit: BoxFit.cover),
                      )
                    else
                      Icon(Icons.add_a_photo_outlined,
                          color: colors.onSurfaceAt(0.54)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${l10n.appointmentPhoto} (${l10n.photoOptional})',
                        style: TextStyle(
                          color: _photoBytes == null
                              ? colors.onSurfaceAt(0.5)
                              : colors.onSurface,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (_photoBytes != null)
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            size: 20, color: colors.onSurfaceAt(0.54)),
                        onPressed: () => setState(() => _photoBytes = null),
                      ),
                  ],
                ),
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
                    style: TextStyle(color: colors.onSurface),
                    decoration: InputDecoration(
                      labelText: l10n.appointmentService,
                      labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                      prefixIcon: Icon(Icons.design_services_outlined,
                          color: colors.onSurfaceAt(0.54)),
                      filled: true,
                      fillColor: colors.onSurfaceAt(0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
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
              style: TextStyle(color: colors.onSurface),
              decoration: InputDecoration(
                labelText: l10n.appointmentPriceOptional,
                labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                prefixIcon: Icon(Icons.payments_outlined,
                    color: colors.onSurfaceAt(0.54)),
                filled: true,
                fillColor: colors.onSurfaceAt(0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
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
            const SizedBox(height: 16),
            // Notes Text Field
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              style: TextStyle(color: colors.onSurface),
              decoration: InputDecoration(
                labelText: l10n.notes,
                labelStyle: TextStyle(color: colors.onSurfaceAt(0.5)),
                prefixIcon: Icon(Icons.note_alt_outlined, color: colors.onSurfaceAt(0.54)),
                filled: true,
                fillColor: colors.onSurfaceAt(0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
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
}
