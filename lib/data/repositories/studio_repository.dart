import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/studio_model.dart';

class StudioRepository {
  final SupabaseClient _client;

  StudioRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetch the authenticated user's studio.
  /// RLS guarantees exactly one row is visible (studio_id = current_studio_id()).
  Future<StudioModel> fetchMyStudio() async {
    final response = await _client.from('studios').select().single();
    return StudioModel.fromJson(response);
  }

  /// Update client-editable studio fields (name, address, phone).
  /// Subscription columns are protected by column-level grants server-side.
  Future<StudioModel> updateStudio(StudioModel studio) async {
    final response = await _client
        .from('studios')
        .update(studio.toJson())
        .eq('id', studio.id)
        .select()
        .single();
    return StudioModel.fromJson(response);
  }

  /// Owner-only, enforced server-side by set_change_approval.
  Future<void> setChangeApproval(bool enabled) async {
    await _client.rpc('set_change_approval', params: {'enabled': enabled});
  }
}
