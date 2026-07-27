import 'package:supabase_flutter/supabase_flutter.dart';

class DeviceTokenRepository {
  final SupabaseClient _client;

  DeviceTokenRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Registers or refreshes this device's FCM token.
  /// `token` has a unique index server-side, so re-installs/account
  /// switches on the same device update the existing row instead of
  /// accumulating duplicates.
  Future<void> upsertToken({
    required String token,
    required String platform,
  }) async {
    await _client.from('device_tokens').upsert(
      {
        'user_id': _client.auth.currentUser!.id,
        'token': token,
        'platform': platform,
      },
      onConflict: 'token',
    );
  }
}
