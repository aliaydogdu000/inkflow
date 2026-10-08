import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/location_model.dart';

/// Studio branches. Everyone in the studio reads them; only the owner
/// writes (RLS). Branches are deactivated, never deleted.
class LocationRepository {
  final SupabaseClient _client;

  LocationRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<LocationModel>> fetchAll() async {
    final response =
        await _client.from('locations').select('*').order('created_at');
    return (response as List<dynamic>)
        .map((json) => LocationModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> add(LocationModel location) async {
    await _client.from('locations').insert(location.toJson());
  }

  Future<void> update(LocationModel location) async {
    await _client
        .from('locations')
        .update(location.toJson())
        .eq('id', location.id!);
  }
}
