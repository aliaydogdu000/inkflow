import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/data/models/appointment_model.dart';
import 'package:inkflow/data/models/payment_model.dart';

AppointmentModel _appointment({double? price, List<PaymentModel>? payments}) =>
    AppointmentModel(
      customerId: 'c',
      appointmentDate: DateTime(2026, 10, 8),
      price: price,
      payments: payments,
    );

void main() {
  group('with an agreed price the amounts decide', () {
    test('a full payment smaller than the price is partial, not paid', () {
      // The test-run case: 500 taken as "full" on a 4.000 job.
      final a = _appointment(
          price: 4000, payments: const [PaymentModel(amount: 500)]);
      expect(a.paymentStatus, 'partial');
      expect(a.balanceDue, 3500);
    });

    test('payments covering the price are paid, whatever their type', () {
      final a = _appointment(price: 1000, payments: const [
        PaymentModel(amount: 300, paymentType: 'deposit'),
        PaymentModel(amount: 700),
      ]);
      expect(a.paymentStatus, 'paid');
    });

    test('only deposits below the price stay a deposit', () {
      final a = _appointment(price: 1000, payments: const [
        PaymentModel(amount: 300, paymentType: 'deposit'),
      ]);
      expect(a.paymentStatus, 'deposit');
    });
  });

  group('without a price only the types are known', () {
    test('any full payment counts as paid', () {
      final a = _appointment(payments: const [PaymentModel(amount: 500)]);
      expect(a.paymentStatus, 'paid');
    });

    test('only deposits are a deposit', () {
      final a = _appointment(
          payments: const [PaymentModel(amount: 500, paymentType: 'deposit')]);
      expect(a.paymentStatus, 'deposit');
    });
  });

  test('no payments, or payments not joined, is unpaid', () {
    expect(_appointment(price: 1000, payments: const []).paymentStatus, 'unpaid');
    expect(_appointment(price: 1000).paymentStatus, 'unpaid');
  });
}
