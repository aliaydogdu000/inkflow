import 'package:equatable/equatable.dart';

import '../../../data/models/appointment_model.dart';

abstract class AppointmentState extends Equatable {
  const AppointmentState();

  @override
  List<Object?> get props => [];
}

class AppointmentInitial extends AppointmentState {
  const AppointmentInitial();
}

class AppointmentLoading extends AppointmentState {
  const AppointmentLoading();
}

class AppointmentLoaded extends AppointmentState {
  final List<AppointmentModel> appointments;
  final DateTime focusedDay;

  const AppointmentLoaded(this.appointments, this.focusedDay);

  @override
  List<Object?> get props => [appointments, focusedDay];
}

class AppointmentError extends AppointmentState {
  final String message;

  const AppointmentError(this.message);

  @override
  List<Object?> get props => [message];
}
