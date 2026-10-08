import 'package:equatable/equatable.dart';

import '../../../core/enums/app_currency.dart';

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

class SetChangeApproval extends StudioEvent {
  final bool enabled;

  const SetChangeApproval(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class UpdateStudioCurrency extends StudioEvent {
  final AppCurrency currency;

  const UpdateStudioCurrency(this.currency);

  @override
  List<Object?> get props => [currency];
}
