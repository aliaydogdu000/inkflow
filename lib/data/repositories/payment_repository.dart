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
}
