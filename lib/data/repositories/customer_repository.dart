import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/customer_model.dart';

class CustomerRepository {
  final SupabaseClient _client;

  CustomerRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetch all customers (can be filtered by studioId in the future).
  /// Anonymized (GDPR/KVKK-erased) customers are excluded — their record
  /// still exists to preserve appointment/consent/payment history, but they
  /// no longer belong in an active customer list.
  /// Ordered by created_at descending.
  Future<List<CustomerModel>> fetchCustomers() async {
    final response = await _client
        .from('customers')
        .select()
        .eq('is_anonymized', false)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((json) => CustomerModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Insert a new customer. Returns the created customer with its new ID.
  Future<CustomerModel> addCustomer(CustomerModel customer) async {
    final response = await _client
        .from('customers')
        .insert(customer.toJson())
        .select()
        .single();
        
    return CustomerModel.fromJson(response);
  }

  /// Update an existing customer. Returns the updated customer.
  Future<CustomerModel> updateCustomer(CustomerModel customer) async {
    if (customer.id == null) {
      throw Exception('Cannot update a customer without an ID');
    }

    final response = await _client
        .from('customers')
        .update(customer.toJson())
        .eq('id', customer.id!)
        .select()
        .single();
        
    return CustomerModel.fromJson(response);
  }

  /// Marks the customer as seen — clears the NEW badge on every device.
  Future<void> markCustomerViewed(String id) async {
    await _client
        .from('customers')
        .update({'viewed_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id);
  }

  /// Short-lived signed URL for the customer's tattoo reference photo
  /// (private tattoo-photos bucket — no public URLs by design).
  Future<String> getPhotoUrl(String path) {
    return _client.storage.from('tattoo-photos').createSignedUrl(path, 300);
  }

  /// GDPR/KVKK right-to-erasure: anonymizes the customer's PII (name, email,
  /// phone) instead of a hard DELETE. A hard delete would CASCADE and
  /// silently destroy their appointment and consent-form history; this
  /// preserves that business/legal record while removing personal data, and
  /// logs the action to `deletion_log` atomically via the RPC.
  /// Bu müşteri için anlaşılan toplam ve ödenen toplam.
  ///
  /// Borç ikisinin farkı ama fark burada hesaplanmıyor: çağıran taraf ham
  /// iki rakamı da gösteriyor, çünkü "anlaşıldı ama ödenmedi" ile "hiç
  /// randevu yok" kullanıcı için farklı şeyler.
  ///
  /// Fiyatı girilmemiş randevular (price null) toplama katılmaz — 0 saymak
  /// müşteriyi borçsuz gösterirdi.
  Future<({double agreed, double paid})> fetchBalance(String customerId) async {
    final appointments = await _client
        .from('appointments')
        .select('price')
        .eq('customer_id', customerId);

    final payments = await _client
        .from('payments')
        .select('amount')
        .eq('customer_id', customerId);

    double agreed = 0;
    for (final row in appointments as List<dynamic>) {
      final price = (row as Map<String, dynamic>)['price'] as num?;
      if (price != null) agreed += price.toDouble();
    }

    double paid = 0;
    for (final row in payments as List<dynamic>) {
      final amount = (row as Map<String, dynamic>)['amount'] as num?;
      if (amount != null) paid += amount.toDouble();
    }

    return (agreed: agreed, paid: paid);
  }

  Future<void> anonymizeCustomer(String id, {String? reason}) async {
    await _client.rpc('anonymize_customer', params: {
      'target_customer_id': id,
      'reason': reason,
    });
  }
}
