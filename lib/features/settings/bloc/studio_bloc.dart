import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/studio_model.dart';
import '../../../data/repositories/studio_repository.dart';
import 'studio_event.dart';
import 'studio_state.dart';

export 'studio_event.dart';
export 'studio_state.dart';

class StudioBloc extends Bloc<StudioEvent, StudioState> {
  final StudioRepository _repository;

  StudioBloc({required StudioRepository repository})
      : _repository = repository,
        super(const StudioInitial()) {
    on<LoadStudio>(_onLoadStudio);
    on<UpdateStudioName>(_onUpdateStudioName);
    on<UpdateStudioCurrency>(_onUpdateStudioCurrency);
    on<SetChangeApproval>(_onSetChangeApproval);
  }

  /// Optimistic: the switch moves at once and moves back if the RPC fails.
  Future<void> _onSetChangeApproval(
    SetChangeApproval event,
    Emitter<StudioState> emit,
  ) async {
    final current = state;
    if (current is! StudioLoaded) return;
    emit(StudioLoaded(
        current.studio.copyWith(requireChangeApproval: event.enabled)));
    try {
      await _repository.setChangeApproval(event.enabled);
    } catch (_) {
      emit(StudioLoaded(current.studio, saveFailed: true));
    }
  }

  Future<void> _onLoadStudio(
    LoadStudio event,
    Emitter<StudioState> emit,
  ) async {
    emit(const StudioLoading());
    try {
      final studio = await _repository.fetchMyStudio();
      emit(StudioLoaded(studio));
    } catch (_) {
      emit(const StudioError());
    }
  }

  Future<void> _onUpdateStudioName(
    UpdateStudioName event,
    Emitter<StudioState> emit,
  ) async {
    await _saveStudio(
      emit,
      (studio) => studio.copyWith(name: event.name),
    );
  }

  Future<void> _onUpdateStudioCurrency(
    UpdateStudioCurrency event,
    Emitter<StudioState> emit,
  ) async {
    await _saveStudio(
      emit,
      (studio) => studio.copyWith(currency: event.currency),
    );
  }

  Future<void> _saveStudio(
    Emitter<StudioState> emit,
    StudioModel Function(StudioModel studio) apply,
  ) async {
    final current = state;
    if (current is! StudioLoaded || current.isSaving) return;

    emit(StudioLoaded(current.studio, isSaving: true));
    try {
      final updated = await _repository.updateStudio(apply(current.studio));
      emit(StudioLoaded(updated));
    } catch (_) {
      // Keep the previous data; UI surfaces the failure via a snackbar.
      emit(StudioLoaded(current.studio, saveFailed: true));
    }
  }
}
