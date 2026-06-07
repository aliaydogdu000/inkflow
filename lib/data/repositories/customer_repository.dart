import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/customer_model.dart';

class CustomerRepository {
  final SupabaseClient _client;

  CustomerRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetch all customers (can be filtered by studioId in the future).
  /// Ordered by created_at descending.
  Future<List<CustomerModel>> fetchCustomers() async {
    final response = await _client
        .from('customers')
        .select()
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

  /// Delete a customer by their ID.
  Future<void> deleteCustomer(String id) async {
    await _client.from('customers').delete().eq('id', id);
  }
}
