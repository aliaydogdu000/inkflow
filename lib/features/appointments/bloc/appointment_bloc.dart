import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/appointment_repository.dart';
import '../../../data/models/appointment_model.dart';
import 'appointment_event.dart';
import 'appointment_state.dart';

export 'appointment_event.dart';
export 'appointment_state.dart';

class AppointmentBloc extends Bloc<AppointmentEvent, AppointmentState> {
  final AppointmentRepository _repository;

  AppointmentBloc({required AppointmentRepository repository})
      : _repository = repository,
        super(const AppointmentInitial()) {
    on<LoadAppointments>(_onLoadAppointments);
    on<AddAppointment>(_onAddAppointment);
    on<UpdateAppointmentStatus>(_onUpdateAppointmentStatus);
    on<DeleteAppointment>(_onDeleteAppointment);
    on<LinkInksToAppointment>(_onLinkInksToAppointment);
  }

  Future<void> _onLoadAppointments(
    LoadAppointments event,
    Emitter<AppointmentState> emit,
  ) async {
    emit(const AppointmentLoading());
    try {
      // Calculate first and last day of the month for event.date to load all events
      final firstDay = DateTime(event.date.year, event.date.month, 1);
      final lastDay = DateTime(event.date.year, event.date.month + 1, 0, 23, 59, 59);

      final appointments = await _repository.fetchAppointments(firstDay, lastDay);
      emit(AppointmentLoaded(appointments, event.date));
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  Future<void> _onAddAppointment(
    AddAppointment event,
    Emitter<AppointmentState> emit,
  ) async {
    final currentState = state;
    if (currentState is AppointmentLoaded) {
      emit(const AppointmentLoading());
      try {
        final newAppointment = await _repository.addAppointment(event.appointment);
        final updatedList = List<AppointmentModel>.from(currentState.appointments)..add(newAppointment);
        updatedList.sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
        emit(AppointmentLoaded(updatedList, currentState.focusedDay));
      } catch (e) {
        emit(AppointmentError(e.toString()));
        emit(currentState);
      }
    }
  }

  Future<void> _onUpdateAppointmentStatus(
    UpdateAppointmentStatus event,
    Emitter<AppointmentState> emit,
  ) async {
    final currentState = state;
    if (currentState is AppointmentLoaded) {
      emit(const AppointmentLoading());
      try {
        final updated = await _repository.updateAppointmentStatus(event.id, event.status);
        final updatedList = currentState.appointments.map((a) {
          return a.id == event.id ? updated : a;
        }).toList();
        emit(AppointmentLoaded(updatedList, currentState.focusedDay));
      } catch (e) {
        emit(AppointmentError(e.toString()));
        emit(currentState);
      }
    }
  }

  Future<void> _onDeleteAppointment(
    DeleteAppointment event,
    Emitter<AppointmentState> emit,
  ) async {
    final currentState = state;
    if (currentState is AppointmentLoaded) {
      emit(const AppointmentLoading());
      try {
        await _repository.deleteAppointment(event.id);
        final updatedList = currentState.appointments.where((a) => a.id != event.id).toList();
        emit(AppointmentLoaded(updatedList, currentState.focusedDay));
      } catch (e) {
        emit(AppointmentError(e.toString()));
        emit(currentState);
      }
    }
  }

  Future<void> _onLinkInksToAppointment(
    LinkInksToAppointment event,
    Emitter<AppointmentState> emit,
  ) async {
    final currentState = state;
    if (currentState is AppointmentLoaded) {
      emit(const AppointmentLoading());
      try {
        await _repository.linkInksToAppointment(event.appointmentId, event.inventoryIds);
        add(LoadAppointments(event.date)); // Reload to get updated nested inks
      } catch (e) {
        emit(AppointmentError(e.toString()));
        emit(currentState);
      }
    }
  }
}
