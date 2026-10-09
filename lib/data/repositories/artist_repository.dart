import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/artist_model.dart';

class ArtistRepository {
  final SupabaseClient _client;

  ArtistRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Fetch all staff (owner + artists) in the caller's studio. RLS already
  /// scopes this to `studio_id = current_studio_id()`, no client-side filter
  /// needed.
  Future<List<ArtistModel>> fetchArtists() async {
    final response =
        // Salary history rides along: owner-only by RLS, so for an artist
        // the nested list is simply empty.
        await _client
            .from('artists')
            .select('*, artist_salaries(monthly_amount, effective_month)')
            .order('created_at');

    return (response as List<dynamic>)
        .map((json) => ArtistModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Returns the current signed-in user's own artist row from an already
  /// fetched list — the single source of truth for role-gating in the UI.
  ArtistModel? findCurrentArtist(List<ArtistModel> artists) {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    for (final artist in artists) {
      if (artist.userId == uid) return artist;
    }
    return null;
  }

  /// Invites a new staff member by email. Creates a pending artist row and
  /// sends an informational email (no link/token — the invited person joins
  /// by signing up normally with this email; `handle_new_user` links them).
  /// Server-side owner check happens inside the Edge Function's forwarded
  /// RPC call, not on the client.
  ///
  /// Returns whether the email was actually delivered — Resend refuses
  /// recipients other than the account owner until a custom domain is
  /// verified, so the invite row can succeed while the email silently fails.
  Future<bool> inviteArtist(String email, String name) async {
    final response = await _client.functions.invoke('invite-artist', body: {
      'email': email,
      'name': name,
    });
    final data = response.data;
    return data is Map && data['emailSent'] == true;
  }

  /// Self-service update (name + working hours only — column grants block
  /// anything else for non-owners, see fix_artists_self_update_column_grants).
  Future<ArtistModel> updateWorkingHours(
    String id,
    Map<String, dynamic> workingHours,
  ) async {
    final response = await _client
        .from('artists')
        .update({'working_hours': workingHours})
        .eq('id', id)
        .select()
        .single();

    return ArtistModel.fromJson(response);
  }

  /// Owner-only role change, enforced server-side by update_artist_role.
  Future<void> updateRole(String id, String role) async {
    await _client.rpc('update_artist_role', params: {
      'target_artist_id': id,
      'new_role': role,
    });
  }

  /// Owner-only commission change, enforced server-side by
  /// update_artist_commission. Deliberately an RPC and not a plain update:
  /// commission_rate is left out of the artists column grants so an artist
  /// cannot raise their own rate through artists_update_own.
  Future<void> updateCommission(String id, double rate) async {
    await _client.rpc('update_artist_commission', params: {
      'target_artist_id': id,
      'new_rate': rate,
    });
  }

  /// Owner-only monthly fixed pay, from [fromMonth] (any day; the month is
  /// what counts) until changed again. Enforced server-side by
  /// set_artist_salary; 0 stops the fixed pay.
  /// Owner-only, enforced by set_artist_location. Null clears it.
  Future<void> setLocation(String id, String? locationId) async {
    await _client.rpc('set_artist_location', params: {
      'target_artist_id': id,
      'target_location_id': locationId,
    });
  }

  Future<void> setSalary(String id, double amount, DateTime fromMonth) async {
    final m = DateTime(fromMonth.year, fromMonth.month);
    await _client.rpc('set_artist_salary', params: {
      'target_artist_id': id,
      'new_amount': amount,
      'from_month':
          '${m.year.toString().padLeft(4, '0')}-${m.month.toString().padLeft(2, '0')}-01',
    });
  }

  /// Owner-only staff removal, enforced server-side by remove_artist.
  Future<void> removeArtist(String id) async {
    await _client.rpc('remove_artist', params: {'target_artist_id': id});
  }
}
