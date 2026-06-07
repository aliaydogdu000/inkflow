import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/appointment_request_model.dart';

class InboxRepository {
  final SupabaseClient _client;

  InboxRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetch pending requests
  Future<List<AppointmentRequestModel>> fetchIncomingRequests() async {
    final response = await _client
        .from('appointment_requests')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((json) => AppointmentRequestModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Update the status of a request
  Future<AppointmentRequestModel> updateRequestStatus(String id, String status) async {
    final response = await _client
        .from('appointment_requests')
        .update({'status': status})
        .eq('id', id)
        .select()
        .single();

    return AppointmentRequestModel.fromJson(response);
  }
}
