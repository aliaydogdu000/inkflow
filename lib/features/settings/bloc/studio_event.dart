import 'package:equatable/equatable.dart';

abstract class StudioEvent extends Equatable {
  const StudioEvent();

  @override
  List<Object?> get props => [];
}

class LoadStudio extends StudioEvent {
  const LoadStudio();
}

class UpdateStudioName extends StudioEvent {
  final String name;

  const UpdateStudioName(this.name);

  @override
  List<Object?> get props => [name];
}
