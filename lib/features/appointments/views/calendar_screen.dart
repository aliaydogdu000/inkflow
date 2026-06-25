import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../../data/models/appointment_model.dart';
import '../../../data/models/customer_model.dart';
import '../../customers/bloc/customer_bloc.dart';
import '../bloc/appointment_bloc.dart';
import '../../../l10n/app_localizations.dart';
import '../../consent_forms/views/consent_form_screen.dart';
import '../../consent_forms/bloc/consent_form_bloc.dart';
import 'take_payment_dialog.dart';
import 'select_inks_sheet.dart';
import '../../inventory/bloc/inventory_bloc.dart';
import '../../finance/bloc/payment_bloc.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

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
        ],
        child: _AddAppointmentForm(selectedDate: _selectedDay),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocListener<AppointmentBloc, AppointmentState>(
      listener: (context, state) {
        if (state is AppointmentError) {
          debugPrint('AppointmentError: ${state.message}');
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: const Color(0xFFCF6679),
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
              return isSameDay(a.appointmentDate, _selectedDay);
            }).toList();

            return Column(
              children: [
                // Calendar Container
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                  ),
                  child: TableCalendar(
                    focusedDay: _focusedDay,
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: _onDaySelected,
                    onPageChanged: _onPageChanged,
                    calendarFormat: CalendarFormat.month,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white70),
                      rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white70),
                    ),
                    daysOfWeekStyle: const DaysOfWeekStyle(
                      weekdayStyle: TextStyle(color: Colors.white60, fontSize: 13),
                      weekendStyle: TextStyle(color: Color(0xFFBB86FC), fontSize: 13),
                    ),
                    calendarStyle: CalendarStyle(
                      defaultTextStyle: const TextStyle(color: Colors.white),
                      weekendTextStyle: const TextStyle(color: Color(0xFFBB86FC)),
                      outsideDaysVisible: false,
                      selectedDecoration: const BoxDecoration(
                        color: Color(0xFFBB86FC),
                        shape: BoxShape.circle,
                      ),
                      todayDecoration: BoxDecoration(
                        color: const Color(0xFFBB86FC).withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: const BoxDecoration(
                        color: Color(0xFF03DAC6),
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
                        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      if (isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: Color(0xFFBB86FC), strokeWidth: 2),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Appointments List
                Expanded(
                  child: dayAppointments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.event_note, size: 48, color: Colors.white.withValues(alpha: 0.15)),
                              const SizedBox(height: 12),
                              Text(
                                l10n.noAppointmentsToday,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 14),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: dayAppointments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final appointment = dayAppointments[index];
                            return _AppointmentCard(appointment: appointment);
                          },
                        ),
                ),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'calendar_fab',
          onPressed: _showAddAppointmentModal,
          backgroundColor: const Color(0xFFBB86FC),
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            l10n.addAppointment,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;

  const _AppointmentCard({required this.appointment});

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return const Color(0xFF03DAC6);
      case 'cancelled':
        return const Color(0xFFCF6679);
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
      case 'pending':
      default:
        return l10n.statusPending;
    }
  }

  Widget _buildConsentFormButton(BuildContext context, AppLocalizations l10n) {
    final hasForm = appointment.consentForms?.isNotEmpty == true;
    final form = hasForm ? appointment.consentForms!.first : null;

    return InkWell(
      onTap: () async {
        final result = await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<ConsentFormBloc>(),
              child: ConsentFormScreen(
                appointmentId: appointment.id ?? '',
                customerId: appointment.customerId,
                existingForm: form,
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
          color: hasForm ? Colors.transparent : const Color(0xFFBB86FC).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: hasForm ? Colors.white30 : const Color(0xFFBB86FC).withValues(alpha: 0.5),
              width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasForm ? Icons.remove_red_eye_outlined : Icons.edit_document,
              size: 12,
              color: hasForm ? Colors.white70 : const Color(0xFFBB86FC),
            ),
            const SizedBox(width: 4),
            Text(
              hasForm ? l10n.viewConsentForm : l10n.fillConsentForm,
              style: TextStyle(
                color: hasForm ? Colors.white70 : const Color(0xFFBB86FC),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final timeStr = DateFormat.Hm(Localizations.localeOf(context).toString()).format(appointment.appointmentDate);
    final customerName = appointment.customer?.name ?? 'Unknown Customer';
    final statusColor = _getStatusColor(appointment.status);
    final statusText = _getStatusText(context, appointment.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          // Time Block
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFBB86FC).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              timeStr,
              style: const TextStyle(
                color: Color(0xFFBB86FC),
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
                Text(
                  customerName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    appointment.notes!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                // Status Badge & Consent Form Button
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: statusColor.withValues(alpha: 0.5), width: 1),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildConsentFormButton(context, l10n),
                  ],
                ),
              ],
            ),
          ),
          // Actions Menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white70),
            onSelected: (value) {
              if (value == 'delete') {
                if (appointment.id != null) {
                  context.read<AppointmentBloc>().add(DeleteAppointment(appointment.id!));
                }
              } else if (value == 'take_payment') {
                showDialog(
                  context: context,
                  builder: (_) => BlocProvider.value(
                    value: context.read<PaymentBloc>(),
                    child: TakePaymentDialog(appointment: appointment),
                  ),
                );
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
                child: Text(l10n.statusConfirmed, style: const TextStyle(color: Color(0xFF03DAC6))),
              ),
              PopupMenuItem(
                value: 'pending',
                child: Text(l10n.statusPending, style: const TextStyle(color: Color(0xFFFFB74D))),
              ),
              PopupMenuItem(
                value: 'cancelled',
                child: Text(l10n.statusCancelled, style: const TextStyle(color: Colors.white54)),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'take_payment',
                child: Text(l10n.takePayment, style: const TextStyle(color: Color(0xFF03DAC6))),
              ),
              PopupMenuItem(
                value: 'select_inks',
                child: Text(l10n.selectUsedInks, style: const TextStyle(color: Color(0xFFBB86FC))),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete / Cancel', style: TextStyle(color: Color(0xFFCF6679))),
              ),
            ],
          ),
        ],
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
  String? _selectedCustomerId;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    // Ensure customers are loaded
    context.read<CustomerBloc>().add(const LoadCustomers());
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFBB86FC),
              surface: Color(0xFF1E1E1E),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.validationCustomerRequired), backgroundColor: const Color(0xFFCF6679)),
      );
      return;
    }
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.validationTimeRequired), backgroundColor: const Color(0xFFCF6679)),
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
        appointmentDate: appointmentDateTime,
        notes: _notesController.text.trim(),
        status: 'pending',
      );

      context.read<AppointmentBloc>().add(AddAppointment(newAppointment));
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.appointmentAdded), backgroundColor: const Color(0xFFBB86FC)),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final keyboardSpace = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + keyboardSpace),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.addAppointment,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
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
                  dropdownColor: const Color(0xFF1E1E1E),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: l10n.selectCustomer,
                    labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                    prefixIcon: const Icon(Icons.person_outline, color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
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
            // Time Selector
            InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time, color: Colors.white54),
                    const SizedBox(width: 12),
                    Text(
                      _selectedTime == null
                          ? l10n.selectTime
                          : _selectedTime!.format(context),
                      style: TextStyle(
                        color: _selectedTime == null ? Colors.white.withValues(alpha: 0.5) : Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Notes Text Field
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: l10n.notes,
                labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                prefixIcon: const Icon(Icons.note_alt_outlined, color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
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
                    child: Text(l10n.cancel, style: const TextStyle(color: Colors.white70)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFBB86FC),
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
}
