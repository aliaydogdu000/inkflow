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

class AddPayment extends PaymentEvent {
  final PaymentModel payment;
  final DateTime currentStart;
  final DateTime currentEnd;

  const AddPayment({
    required this.payment,
    required this.currentStart,
    required this.currentEnd,
  });

  @override
  List<Object?> get props => [payment, currentStart, currentEnd];
}
