import 'dart:typed_data';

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

  /// Optional tattoo reference photo — uploaded by the bloc before insert
  /// (keeps Storage access out of the view layer).
  final Uint8List? photoBytes;

  const AddAppointment(this.appointment, {this.photoBytes});

  @override
  List<Object?> get props => [appointment, photoBytes];
}

/// Attach/replace the tattoo photo of an existing appointment.
class UpdateAppointmentPhoto extends AppointmentEvent {
  final String id;
  final Uint8List photoBytes;

  const UpdateAppointmentPhoto({required this.id, required this.photoBytes});

  @override
  List<Object?> get props => [id, photoBytes];
}

class UpdateAppointmentStatus extends AppointmentEvent {
  final String id;
  final String status;

  const UpdateAppointmentStatus({required this.id, required this.status});

  @override
  List<Object?> get props => [id, status];
}

/// Saves an edited appointment (date, time, artist, customer, service,
/// duration, price, notes). Status and photo have their own events.
class UpdateAppointment extends AppointmentEvent {
  final AppointmentModel appointment;

  const UpdateAppointment(this.appointment);

  @override
  List<Object?> get props => [appointment];
}

class UpdateAppointmentDuration extends AppointmentEvent {
  final String id;

  /// Null clears the duration.
  final int? minutes;

  const UpdateAppointmentDuration({required this.id, required this.minutes});

  @override
  List<Object?> get props => [id, minutes];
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
