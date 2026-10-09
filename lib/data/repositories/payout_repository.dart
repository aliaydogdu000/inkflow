import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/payout_model.dart';

/// Hakediş: per-artist earnings from the `artist_earnings` RPC and the
/// payouts recorded against them. Both are owner-only server-side; for anyone
/// else the RPC returns no rows and the table returns nothing.
class PayoutRepository {
  final SupabaseClient _client;

  PayoutRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// [end] is exclusive.
  Future<List<ArtistEarnings>> fetchEarnings(DateTime start, DateTime end) async {
    final response = await _client.rpc('artist_earnings', params: {
      'period_start': start.toUtc().toIso8601String(),
      'period_end': end.toUtc().toIso8601String(),
    });

    return (response as List<dynamic>)
        .map((json) => ArtistEarnings.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Per-branch split of the period's takings; [end] is exclusive.
  Future<List<LocationEarnings>> fetchEarningsByLocation(
      DateTime start, DateTime end) async {
    final response = await _client.rpc('artist_earnings_by_location', params: {
      'period_start': start.toUtc().toIso8601String(),
      'period_end': end.toUtc().toIso8601String(),
    });

    return (response as List<dynamic>)
        .map((json) => LocationEarnings.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<PayoutModel>> fetchPayouts(String artistId) async {
    final response = await _client
        .from('artist_payouts')
        .select('*')
        .eq('artist_id', artistId)
        .order('paid_at', ascending: false)
        .limit(100);

    return (response as List<dynamic>)
        .map((json) => PayoutModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Every payout in [start, end), all artists — the Overview's cost side.
  Future<List<PayoutModel>> fetchPayoutsBetween(DateTime start, DateTime end) async {
    final response = await _client
        .from('artist_payouts')
        .select('*')
        .gte('paid_at', start.toUtc().toIso8601String())
        .lt('paid_at', end.toUtc().toIso8601String());

    return (response as List<dynamic>)
        .map((json) => PayoutModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> addPayout(PayoutModel payout) async {
    await _client.from('artist_payouts').insert(payout.toJson());
  }

  Future<void> deletePayout(String id) async {
    await _client.from('artist_payouts').delete().eq('id', id);
  }
}
