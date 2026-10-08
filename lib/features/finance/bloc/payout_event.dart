part of 'payout_bloc.dart';

abstract class PayoutEvent extends Equatable {
  const PayoutEvent();

  @override
  List<Object?> get props => [];
}

/// Loads hakediş for the calendar month containing [month].
class LoadPayouts extends PayoutEvent {
  final DateTime month;

  const LoadPayouts(this.month);

  @override
  List<Object?> get props => [month];
}

class RecordPayout extends PayoutEvent {
  final PayoutModel payout;

  /// The month on screen, reloaded afterwards.
  final DateTime month;

  const RecordPayout({required this.payout, required this.month});

  @override
  List<Object?> get props => [payout, month];
}

class DeletePayout extends PayoutEvent {
  final String id;
  final DateTime month;

  const DeletePayout({required this.id, required this.month});

  @override
  List<Object?> get props => [id, month];
}
