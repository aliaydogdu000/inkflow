import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/change_request_model.dart';

/// Appointment change requests. RLS shows owners every request in the
/// studio and everyone else only their own.
class ChangeRequestRepository {
  final SupabaseClient _client;

  ChangeRequestRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<ChangeRequestModel>> fetchPending() async {
    final response = await _client
        .from('appointment_change_requests')
        .select('*, appointments(customers(name))')
        .eq('status', 'pending')
        .order('created_at');

    return (response as List<dynamic>)
        .map((json) => ChangeRequestModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> create(ChangeRequestModel request) async {
    await _client.from('appointment_change_requests').insert(request.toJson());
  }

  /// Owner-only, enforced by decide_change_request; approving applies the
  /// change to the appointment in the same transaction.
  Future<void> decide(String id, {required bool approve}) async {
    await _client.rpc('decide_change_request', params: {
      'request_id': id,
      'approve': approve,
    });
  }

  /// The requester takes back a request that is still pending.
  Future<void> withdraw(String id) async {
    await _client.from('appointment_change_requests').delete().eq('id', id);
  }
}
