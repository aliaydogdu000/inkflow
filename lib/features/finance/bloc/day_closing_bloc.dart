import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/day_closing_model.dart';
import '../../../data/repositories/day_closing_repository.dart';

part 'day_closing_event.dart';
part 'day_closing_state.dart';

class DayClosingBloc extends Bloc<DayClosingEvent, DayClosingState> {
  final DayClosingRepository _repository;

  DayClosingBloc({required DayClosingRepository repository})
      : _repository = repository,
        super(DayClosingInitial()) {
    on<LoadDayClosings>(_onLoad);
    on<SaveDayClosing>(_onSave);
    on<DeleteDayClosing>(_onDelete);
  }

  Future<void> _onLoad(LoadDayClosings event, Emitter<DayClosingState> emit) async {
    emit(DayClosingLoading());
    try {
      emit(DayClosingLoaded(await _repository.fetchRecent()));
    } catch (e) {
      emit(DayClosingError(e.toString()));
    }
  }

  Future<void> _onSave(SaveDayClosing event, Emitter<DayClosingState> emit) async {
    try {
      await _repository.addClosing(event.closing);
      add(const LoadDayClosings());
    } catch (e) {
      emit(DayClosingError(e.toString()));
    }
  }

  Future<void> _onDelete(DeleteDayClosing event, Emitter<DayClosingState> emit) async {
    try {
      await _repository.deleteClosing(event.id);
      add(const LoadDayClosings());
    } catch (e) {
      emit(DayClosingError(e.toString()));
    }
  }
}
