import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/change_request_model.dart';
import '../../../data/repositories/change_request_repository.dart';

part 'change_request_event.dart';
part 'change_request_state.dart';

/// Pending appointment change requests: all of them for an owner, one's
/// own for anyone else (RLS decides which).
class ChangeRequestBloc extends Bloc<ChangeRequestEvent, ChangeRequestState> {
  final ChangeRequestRepository _repository;

  ChangeRequestBloc({required ChangeRequestRepository repository})
      : _repository = repository,
        super(const ChangeRequestState()) {
    on<LoadChangeRequests>(_onLoad);
    on<CreateChangeRequest>(_onCreate);
    on<DecideChangeRequest>(_onDecide);
    on<WithdrawChangeRequest>(_onWithdraw);
  }

  Future<void> _reload(Emitter<ChangeRequestState> emit) async {
    final pending = await _repository.fetchPending();
    emit(ChangeRequestState(pending: pending));
  }

  Future<void> _onLoad(
      LoadChangeRequests event, Emitter<ChangeRequestState> emit) async {
    try {
      await _reload(emit);
    } catch (e) {
      emit(ChangeRequestState(pending: state.pending, error: e.toString()));
    }
  }

  Future<void> _onCreate(
      CreateChangeRequest event, Emitter<ChangeRequestState> emit) async {
    try {
      await _repository.create(event.request);
      await _reload(emit);
    } catch (e) {
      emit(ChangeRequestState(pending: state.pending, error: e.toString()));
    }
  }

  Future<void> _onDecide(
      DecideChangeRequest event, Emitter<ChangeRequestState> emit) async {
    try {
      await _repository.decide(event.id, approve: event.approve);
      await _reload(emit);
      event.onDone?.call();
    } catch (e) {
      emit(ChangeRequestState(pending: state.pending, error: e.toString()));
    }
  }

  Future<void> _onWithdraw(
      WithdrawChangeRequest event, Emitter<ChangeRequestState> emit) async {
    try {
      await _repository.withdraw(event.id);
      await _reload(emit);
    } catch (e) {
      emit(ChangeRequestState(pending: state.pending, error: e.toString()));
    }
  }
}
