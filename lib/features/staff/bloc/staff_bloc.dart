import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/artist_model.dart';
import '../../../core/utils/turkish_case.dart';
import '../../../data/repositories/artist_repository.dart';
import 'staff_event.dart';
import 'staff_state.dart';

export 'staff_event.dart';
export 'staff_state.dart';

class StaffBloc extends Bloc<StaffEvent, StaffState> {
  /// Marker code surfaced when the invite row was saved but the email was
  /// not delivered (Resend domain not verified yet). The UI maps this to a
  /// localized warning instead of showing it raw.
  static const inviteEmailNotSent = 'invite_email_not_sent';

  final ArtistRepository _repository;
  List<ArtistModel> _allArtists = [];

  StaffBloc({required ArtistRepository repository})
      : _repository = repository,
        super(const StaffInitial()) {
    on<LoadArtists>(_onLoadArtists);
    on<InviteArtist>(_onInviteArtist);
    on<UpdateWorkingHours>(_onUpdateWorkingHours);
    on<UpdateArtistRole>(_onUpdateArtistRole);
    on<UpdateArtistPay>(_onUpdateArtistPay);
    on<UpdateArtistLocation>(_onUpdateArtistLocation);
    on<RemoveArtist>(_onRemoveArtist);
  }

  StaffLoaded _loadedState({List<ArtistModel>? artists}) {
    return StaffLoaded(
      artists ?? _allArtists,
      currentArtist: _repository.findCurrentArtist(_allArtists),
    );
  }

  List<ArtistModel> _filtered(String query) {
    if (query.isEmpty) return _allArtists;
    final lower = foldForSearch(query);
    return _allArtists
        .where((a) =>
            foldForSearch(a.name).contains(lower) ||
            (a.email != null && foldForSearch(a.email!).contains(lower)))
        .toList();
  }

  Future<void> _onLoadArtists(
    LoadArtists event,
    Emitter<StaffState> emit,
  ) async {
    emit(const StaffLoading());
    try {
      _allArtists = await _repository.fetchArtists();
      emit(_loadedState(artists: _filtered(event.query)));
    } catch (e) {
      emit(StaffError(e.toString()));
    }
  }

  Future<void> _onInviteArtist(
    InviteArtist event,
    Emitter<StaffState> emit,
  ) async {
    final currentState = state;
    emit(const StaffLoading());
    try {
      final emailSent =
          await _repository.inviteArtist(event.email, event.name);
      _allArtists = await _repository.fetchArtists();
      if (!emailSent) {
        // Invite row exists; only the notification email failed. Surface a
        // warning but still land on the refreshed list.
        emit(const StaffError(inviteEmailNotSent));
      }
      emit(_loadedState());
    } catch (e) {
      emit(StaffError(e.toString()));
      if (currentState is StaffLoaded) emit(currentState);
    }
  }

  Future<void> _onUpdateWorkingHours(
    UpdateWorkingHours event,
    Emitter<StaffState> emit,
  ) async {
    final currentState = state;
    emit(const StaffLoading());
    try {
      final updated =
          await _repository.updateWorkingHours(event.id, event.workingHours);
      final index = _allArtists.indexWhere((a) => a.id == updated.id);
      if (index != -1) _allArtists[index] = updated;
      emit(_loadedState());
    } catch (e) {
      emit(StaffError(e.toString()));
      if (currentState is StaffLoaded) emit(currentState);
    }
  }

  Future<void> _onUpdateArtistRole(
    UpdateArtistRole event,
    Emitter<StaffState> emit,
  ) async {
    final currentState = state;
    emit(const StaffLoading());
    try {
      await _repository.updateRole(event.id, event.role);
      _allArtists = await _repository.fetchArtists();
      emit(_loadedState());
    } catch (e) {
      emit(StaffError(e.toString()));
      if (currentState is StaffLoaded) emit(currentState);
    }
  }

  Future<void> _onUpdateArtistPay(
    UpdateArtistPay event,
    Emitter<StaffState> emit,
  ) async {
    final currentState = state;
    final before = _allArtists.where((a) => a.id == event.id).firstOrNull;
    emit(const StaffLoading());
    try {
      // Only what changed is written: a new salary row each save would
      // clutter the history for nothing.
      if (before == null || before.commissionRate != event.rate) {
        await _repository.updateCommission(event.id, event.rate);
      }
      if (before == null || (before.monthlySalary ?? 0) != event.salary) {
        // From this month, full month (decision 2026-10-09).
        await _repository.setSalary(event.id, event.salary, DateTime.now());
      }
      _allArtists = await _repository.fetchArtists();
      emit(_loadedState());
    } catch (e) {
      emit(StaffError(e.toString()));
      if (currentState is StaffLoaded) emit(currentState);
    }
  }

  Future<void> _onUpdateArtistLocation(
    UpdateArtistLocation event,
    Emitter<StaffState> emit,
  ) async {
    final currentState = state;
    emit(const StaffLoading());
    try {
      await _repository.setLocation(event.id, event.locationId);
      _allArtists = await _repository.fetchArtists();
      emit(_loadedState());
    } catch (e) {
      emit(StaffError(e.toString()));
      if (currentState is StaffLoaded) emit(currentState);
    }
  }

  Future<void> _onRemoveArtist(
    RemoveArtist event,
    Emitter<StaffState> emit,
  ) async {
    final currentState = state;
    emit(const StaffLoading());
    try {
      await _repository.removeArtist(event.id);
      _allArtists.removeWhere((a) => a.id == event.id);
      emit(_loadedState());
    } catch (e) {
      emit(StaffError(e.toString()));
      if (currentState is StaffLoaded) emit(currentState);
    }
  }
}
