import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/day_closing_model.dart';

/// End-of-day counts. Owner-only server-side, like the rest of Finance.
class DayClosingRepository {
  final SupabaseClient _client;

  DayClosingRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<DayClosingModel>> fetchRecent({int limit = 60}) async {
    final response = await _client
        .from('day_closings')
        .select('*')
        .order('closing_date', ascending: false)
        .limit(limit);

    return (response as List<dynamic>)
        .map((json) => DayClosingModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> addClosing(DayClosingModel closing) async {
    await _client.from('day_closings').insert(closing.toJson());
  }

  Future<void> deleteClosing(String id) async {
    await _client.from('day_closings').delete().eq('id', id);
  }
}
