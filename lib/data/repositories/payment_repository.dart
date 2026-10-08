import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/payment_model.dart';

class PaymentRepository {
  final SupabaseClient _client;

  PaymentRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<PaymentModel>> fetchPayments(DateTime start, DateTime end) async {
    final response = await _client
        .from('payments')
        .select('*')
        .gte('payment_date', start.toUtc().toIso8601String())
        .lte('payment_date', end.toUtc().toIso8601String())
        .order('payment_date', ascending: false);

    return (response as List<dynamic>)
        .map((json) => PaymentModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<PaymentModel> addPayment(PaymentModel payment) async {
    final response = await _client
        .from('payments')
        .insert(payment.toJson())
        .select('*')
        .single();

    return PaymentModel.fromJson(response);
  }

  /// Saves the parts of a split payment (cash + card, say) in one insert, so
  /// a dropped connection cannot leave half a payment behind.
  Future<List<PaymentModel>> addPayments(List<PaymentModel> payments) async {
    if (payments.length == 1) return [await addPayment(payments.single)];
    final response = await _client
        .from('payments')
        .insert(payments.map((p) => p.toJson()).toList())
        .select('*');

    return (response as List<dynamic>)
        .map((json) => PaymentModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Removes a payment entered by mistake. The audit log keeps a copy of
  /// the deleted row and who deleted it.
  Future<void> deletePayment(String id) async {
    await _client.from('payments').delete().eq('id', id);
  }
}
