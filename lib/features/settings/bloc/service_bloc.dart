import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/service_model.dart';
import '../../../data/repositories/service_repository.dart';

part 'service_event.dart';
part 'service_state.dart';

class ServiceBloc extends Bloc<ServiceEvent, ServiceState> {
  final ServiceRepository _repository;

  ServiceBloc({required ServiceRepository repository})
      : _repository = repository,
        super(ServiceInitial()) {
    on<LoadServices>(_onLoad);
    on<AddService>(_onAdd);
    on<UpdateService>(_onUpdate);
    on<DeleteService>(_onDelete);
  }

  Future<void> _reload(Emitter<ServiceState> emit) async {
    final services = await _repository.fetchServices();
    emit(ServiceLoaded(services));
  }

  Future<void> _onLoad(LoadServices event, Emitter<ServiceState> emit) async {
    emit(ServiceLoading());
    try {
      await _reload(emit);
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  Future<void> _onAdd(AddService event, Emitter<ServiceState> emit) async {
    final previous = state;
    try {
      await _repository.addService(event.service);
      await _reload(emit);
    } catch (e) {
      emit(ServiceError(e.toString()));
      if (previous is ServiceLoaded) emit(previous);
    }
  }

  Future<void> _onUpdate(UpdateService event, Emitter<ServiceState> emit) async {
    final previous = state;
    try {
      await _repository.updateService(event.service);
      await _reload(emit);
    } catch (e) {
      emit(ServiceError(e.toString()));
      if (previous is ServiceLoaded) emit(previous);
    }
  }

  Future<void> _onDelete(DeleteService event, Emitter<ServiceState> emit) async {
    final previous = state;
    try {
      await _repository.deleteService(event.id);
      await _reload(emit);
    } catch (e) {
      emit(ServiceError(e.toString()));
      if (previous is ServiceLoaded) emit(previous);
    }
  }
}
