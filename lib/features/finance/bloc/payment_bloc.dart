import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/payment_model.dart';
import '../../../data/repositories/payment_repository.dart';

part 'payment_event.dart';
part 'payment_state.dart';

class PaymentBloc extends Bloc<PaymentEvent, PaymentState> {
  final PaymentRepository _paymentRepository;

  PaymentBloc({required PaymentRepository paymentRepository})
      : _paymentRepository = paymentRepository,
        super(PaymentInitial()) {
    on<LoadPayments>(_onLoadPayments);
    on<AddPayment>(_onAddPayment);
    on<DeletePayment>(_onDeletePayment);
  }

  Future<void> _onDeletePayment(DeletePayment event, Emitter<PaymentState> emit) async {
    try {
      await _paymentRepository.deletePayment(event.id);
      add(LoadPayments(event.currentStart, event.currentEnd));
    } catch (e) {
      emit(PaymentError(e.toString()));
    }
  }

  Future<void> _onLoadPayments(LoadPayments event, Emitter<PaymentState> emit) async {
    emit(PaymentLoading());
    try {
      final payments = await _paymentRepository.fetchPayments(event.start, event.end);
      final double totalRevenue = payments.fold(0, (sum, item) => sum + item.amount);
      emit(PaymentLoaded(payments, totalRevenue));
    } catch (e) {
      emit(PaymentError(e.toString()));
    }
  }

  Future<void> _onAddPayment(AddPayment event, Emitter<PaymentState> emit) async {
    try {
      await _paymentRepository.addPayments(event.payments);
      add(LoadPayments(event.currentStart, event.currentEnd));
    } catch (e) {
      emit(PaymentError(e.toString()));
    }
  }
}
