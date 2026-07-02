import 'package:equatable/equatable.dart';

import '../../../data/models/studio_model.dart';

abstract class StudioState extends Equatable {
  const StudioState();

  @override
  List<Object?> get props => [];
}

class StudioInitial extends StudioState {
  const StudioInitial();
}

class StudioLoading extends StudioState {
  const StudioLoading();
}

class StudioLoaded extends StudioState {
  final StudioModel studio;
  final bool isSaving;
  final bool saveFailed;

  const StudioLoaded(this.studio, {this.isSaving = false, this.saveFailed = false});

  @override
  List<Object?> get props => [studio, isSaving, saveFailed];
}

class StudioError extends StudioState {
  const StudioError();
}
