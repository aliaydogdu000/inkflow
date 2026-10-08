part of 'day_closing_bloc.dart';

abstract class DayClosingEvent extends Equatable {
  const DayClosingEvent();

  @override
  List<Object?> get props => [];
}

class LoadDayClosings extends DayClosingEvent {
  const LoadDayClosings();
}

class SaveDayClosing extends DayClosingEvent {
  final DayClosingModel closing;

  const SaveDayClosing(this.closing);

  @override
  List<Object?> get props => [closing];
}

class DeleteDayClosing extends DayClosingEvent {
  final String id;

  const DeleteDayClosing(this.id);

  @override
  List<Object?> get props => [id];
}
