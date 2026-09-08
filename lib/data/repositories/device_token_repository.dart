import 'package:supabase_flutter/supabase_flutter.dart';

class DeviceTokenRepository {
  final SupabaseClient _client;

  DeviceTokenRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Registers or refreshes this device's FCM token.
  ///
  /// Deliberately a delete-then-insert rather than an upsert: `studio_id` is
  /// filled by the column's `current_studio_id()` default, and defaults only
  /// apply on INSERT. An upsert that conflicts on `token` performs an UPDATE of
  /// the supplied columns only, so `studio_id` would keep pointing at whatever
  /// studio the row was first created under — an artist who moved to another
  /// studio would then receive the old studio's notifications and none of their
  /// own.
  ///
  /// The delete is scoped by RLS to rows owned by the caller, so it can never
  /// remove another account's registration.
  Future<void> upsertToken({
    required String token,
    required String platform,
  }) async {
    await _client.from('device_tokens').delete().eq('token', token);
    await _client.from('device_tokens').insert({
      'user_id': _client.auth.currentUser!.id,
      'token': token,
      'platform': platform,
    });
  }

  /// Removes this device's registration, so a signed-out device stops
  /// receiving the studio's notifications.
  Future<void> deleteToken({required String token}) async {
    await _client.from('device_tokens').delete().eq('token', token);
  }
}
