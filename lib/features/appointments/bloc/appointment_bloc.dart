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
    on<UpdateAppointmentPhoto>(_onUpdateAppointmentPhoto);
    on<UpdateAppointmentStatus>(_onUpdateAppointmentStatus);
    on<UpdateAppointmentDuration>(_onUpdateAppointmentDuration);
    on<UpdateAppointment>(_onUpdateAppointment);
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
        var appointment = event.appointment;
        // Photo upload failure must not sink the appointment itself — save
        // it photoless instead (the card menu can attach one later).
        if (event.photoBytes != null) {
          try {
            final path = await _repository.uploadTattooPhoto(event.photoBytes!);
            appointment = appointment.copyWith(photoPath: path);
          } catch (_) {
            // swallowed on purpose; see comment above
          }
        }
        final newAppointment = await _repository.addAppointment(appointment);
        final updatedList = List<AppointmentModel>.from(currentState.appointments)..add(newAppointment);
        updatedList.sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
        emit(AppointmentLoaded(updatedList, currentState.focusedDay));
      } catch (e) {
        emit(AppointmentError(e.toString()));
        emit(currentState);
      }
    }
  }

  Future<void> _onUpdateAppointmentPhoto(
    UpdateAppointmentPhoto event,
    Emitter<AppointmentState> emit,
  ) async {
    final currentState = state;
    if (currentState is AppointmentLoaded) {
      emit(const AppointmentLoading());
      try {
        final path = await _repository.uploadTattooPhoto(event.photoBytes);
        final updated = await _repository.updateAppointmentPhoto(event.id, path);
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

  Future<void> _onUpdateAppointment(
    UpdateAppointment event,
    Emitter<AppointmentState> emit,
  ) async {
    final currentState = state;
    if (currentState is AppointmentLoaded) {
      emit(const AppointmentLoading());
      try {
        await _repository.updateAppointment(event.appointment);
        // Reloaded rather than patched: a reschedule can move the
        // appointment out of the loaded month.
        final appointments = await _repository.fetchAppointments(
          DateTime(currentState.focusedDay.year, currentState.focusedDay.month, 1),
          DateTime(currentState.focusedDay.year, currentState.focusedDay.month + 1, 0, 23, 59, 59),
        );
        emit(AppointmentLoaded(appointments, currentState.focusedDay));
      } catch (e) {
        emit(AppointmentError(e.toString()));
        emit(currentState);
      }
    }
  }

  Future<void> _onUpdateAppointmentDuration(
    UpdateAppointmentDuration event,
    Emitter<AppointmentState> emit,
  ) async {
    final currentState = state;
    if (currentState is AppointmentLoaded) {
      emit(const AppointmentLoading());
      try {
        final updated =
            await _repository.updateAppointmentDuration(event.id, event.minutes);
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
