part of 'day_closing_bloc.dart';

abstract class DayClosingState extends Equatable {
  const DayClosingState();

  @override
  List<Object?> get props => [];
}

class DayClosingInitial extends DayClosingState {}

class DayClosingLoading extends DayClosingState {}

class DayClosingLoaded extends DayClosingState {
  /// Newest first.
  final List<DayClosingModel> closings;

  const DayClosingLoaded(this.closings);

  /// The closing of [day] for [locationId] (null = the whole studio).
  DayClosingModel? forDay(DateTime day, {String? locationId}) {
    for (final c in closings) {
      if (c.closingDate.year == day.year &&
          c.closingDate.month == day.month &&
          c.closingDate.day == day.day &&
          c.locationId == locationId) {
        return c;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [closings];
}

class DayClosingError extends DayClosingState {
  final String message;

  const DayClosingError(this.message);

  @override
  List<Object?> get props => [message];
}
