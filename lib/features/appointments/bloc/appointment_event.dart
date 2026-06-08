import 'package:equatable/equatable.dart';

import '../../../data/models/appointment_model.dart';

abstract class AppointmentEvent extends Equatable {
  const AppointmentEvent();

  @override
  List<Object?> get props => [];
}

class LoadAppointments extends AppointmentEvent {
  final DateTime date;

  const LoadAppointments(this.date);

  @override
  List<Object?> get props => [date];
}

class AddAppointment extends AppointmentEvent {
  final AppointmentModel appointment;

  const AddAppointment(this.appointment);

  @override
  List<Object?> get props => [appointment];
}

class UpdateAppointmentStatus extends AppointmentEvent {
  final String id;
  final String status;

  const UpdateAppointmentStatus({required this.id, required this.status});

  @override
  List<Object?> get props => [id, status];
}

class DeleteAppointment extends AppointmentEvent {
  final String id;

  const DeleteAppointment(this.id);

  @override
  List<Object?> get props => [id];
}

class LinkInksToAppointment extends AppointmentEvent {
  final String appointmentId;
  final List<String> inventoryIds;
  final DateTime date;

  const LinkInksToAppointment({
    required this.appointmentId,
    required this.inventoryIds,
    required this.date,
  });

  @override
  List<Object?> get props => [appointmentId, inventoryIds, date];
}
