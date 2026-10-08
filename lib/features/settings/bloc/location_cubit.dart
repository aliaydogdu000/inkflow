import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/location_model.dart';
import '../../../data/repositories/location_repository.dart';

class LocationState extends Equatable {
  final List<LocationModel> all;
  final String? error;

  const LocationState({this.all = const [], this.error});

  List<LocationModel> get active => all.where((l) => l.isActive).toList();

  /// Branch pickers and filters only make sense with two or more; with one
  /// branch every appointment is simply there.
  bool get isMultiLocation => active.length >= 2;

  String? nameOf(String? id) {
    if (id == null) return null;
    for (final l in all) {
      if (l.id == id) return l.name;
    }
    return null;
  }

  @override
  List<Object?> get props => [all, error];
}

class LocationCubit extends Cubit<LocationState> {
  final LocationRepository _repository;

  LocationCubit({required LocationRepository repository})
      : _repository = repository,
        super(const LocationState());

  Future<void> load() async {
    try {
      emit(LocationState(all: await _repository.fetchAll()));
    } catch (e) {
      emit(LocationState(all: state.all, error: e.toString()));
    }
  }

  Future<void> add(LocationModel location) async {
    try {
      await _repository.add(location);
      await load();
    } catch (e) {
      emit(LocationState(all: state.all, error: e.toString()));
    }
  }

  Future<void> update(LocationModel location) async {
    try {
      await _repository.update(location);
      await load();
    } catch (e) {
      emit(LocationState(all: state.all, error: e.toString()));
    }
  }
}
