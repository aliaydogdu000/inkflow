part of 'payment_bloc.dart';

abstract class PaymentEvent extends Equatable {
  const PaymentEvent();

  @override
  List<Object?> get props => [];
}

class LoadPayments extends PaymentEvent {
  final DateTime start;
  final DateTime end;

  const LoadPayments(this.start, this.end);

  @override
  List<Object?> get props => [start, end];
}

/// One payment, or the parts of a split one (cash + card) saved together.
class AddPayment extends PaymentEvent {
  final List<PaymentModel> payments;
  final DateTime currentStart;
  final DateTime currentEnd;

  const AddPayment({
    required this.payments,
    required this.currentStart,
    required this.currentEnd,
  });

  @override
  List<Object?> get props => [payments, currentStart, currentEnd];
}

class DeletePayment extends PaymentEvent {
  final String id;
  final DateTime currentStart;
  final DateTime currentEnd;

  const DeletePayment({
    required this.id,
    required this.currentStart,
    required this.currentEnd,
  });

  @override
  List<Object?> get props => [id, currentStart, currentEnd];
}
