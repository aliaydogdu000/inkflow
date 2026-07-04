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

  /// Atomically claims a pending request by flipping its status — the
  /// `eq('status', 'pending')` filter makes this a compare-and-set, so when
  /// two devices act on the same request simultaneously only one wins.
  /// Returns false when someone else already handled it (0 rows matched).
  Future<bool> claimRequest(String id, String status) async {
    final response = await _client
        .from('appointment_requests')
        .update({'status': status})
        .eq('id', id)
        .eq('status', 'pending')
        .select();

    return (response as List<dynamic>).isNotEmpty;
  }
}
