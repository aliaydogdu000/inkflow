import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/audit_entry_model.dart';

/// Read-only: the audit log is written by database triggers and is
/// owner-only by RLS. There is deliberately no write method.
class AuditRepository {
  final SupabaseClient _client;

  AuditRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<AuditEntry>> fetchRecent({int limit = 200}) async {
    final response = await _client
        .from('audit_log')
        .select('*')
        .order('created_at', ascending: false)
        .limit(limit);

    return (response as List<dynamic>)
        .map((json) => AuditEntry.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
