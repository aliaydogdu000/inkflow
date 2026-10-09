part of 'payout_bloc.dart';

abstract class PayoutState extends Equatable {
  const PayoutState();

  @override
  List<Object?> get props => [];
}

class PayoutInitial extends PayoutState {}

class PayoutLoading extends PayoutState {}

class PayoutRow extends Equatable {
  final ArtistModel artist;
  final ArtistEarnings earnings;

  /// The month's takings split by branch (key null = no branch).
  final Map<String?, LocationEarnings> byLocation;

  const PayoutRow({
    required this.artist,
    required this.earnings,
    this.byLocation = const {},
  });

  @override
  List<Object?> get props => [artist, earnings, byLocation];
}

class PayoutLoaded extends PayoutState {
  final DateTime month;
  final List<PayoutRow> rows;

  const PayoutLoaded({required this.month, required this.rows});

  /// What the studio owes across all artists. An overpaid artist (negative
  /// balance) is not netted against the others.
  double get totalOutstanding => rows.fold(
      0, (sum, r) => r.earnings.balance > 0 ? sum + r.earnings.balance : sum);

  @override
  List<Object?> get props => [month, rows];
}

class PayoutError extends PayoutState {
  final String message;

  const PayoutError(this.message);

  @override
  List<Object?> get props => [message];
}
