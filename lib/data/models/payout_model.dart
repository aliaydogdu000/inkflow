import 'package:equatable/equatable.dart';

/// Money paid out to an artist against their hakediş (`artist_payouts`).
class PayoutModel extends Equatable {
  final String? id;
  final String artistId;
  final double amount;
  final DateTime? paidAt;
  final String? note;

  const PayoutModel({
    this.id,
    required this.artistId,
    required this.amount,
    this.paidAt,
    this.note,
  });

  factory PayoutModel.fromJson(Map<String, dynamic> json) {
    return PayoutModel(
      id: json['id'] as String?,
      artistId: json['artist_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      paidAt: json['paid_at'] != null
          ? DateTime.parse(json['paid_at'] as String).toLocal()
          : null,
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'artist_id': artistId,
      'amount': amount,
      if (paidAt != null) 'paid_at': paidAt!.toUtc().toIso8601String(),
      if (note != null && note!.isNotEmpty) 'note': note,
    };
  }

  @override
  List<Object?> get props => [id, artistId, amount, paidAt, note];
}

/// One row of `artist_earnings(period_start, period_end)`.
///
/// [collected], [earned] and [paid] cover the requested period; [balance] is
/// all-time earned minus all-time paid — what the studio still owes.
/// [earned] includes [salary], the fixed monthly part for the period.
class ArtistEarnings extends Equatable {
  final String artistId;
  final double collected;
  final double earned;
  final double paid;
  final double balance;
  final double salary;

  const ArtistEarnings({
    required this.artistId,
    this.collected = 0,
    this.earned = 0,
    this.paid = 0,
    this.balance = 0,
    this.salary = 0,
  });

  factory ArtistEarnings.fromJson(Map<String, dynamic> json) {
    double n(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return ArtistEarnings(
      artistId: json['artist_id'] as String,
      collected: n('collected'),
      earned: n('earned'),
      paid: n('paid'),
      balance: n('balance'),
      salary: n('salary'),
    );
  }

  @override
  List<Object?> get props => [artistId, collected, earned, paid, balance, salary];
}

/// One row of `artist_earnings_by_location`: an artist's takings and
/// commission share at one branch over a period. Information only — the
/// payout itself stays studio-wide, and a fixed salary is not split.
class LocationEarnings extends Equatable {
  final String artistId;

  /// Null for payments with no branch.
  final String? locationId;
  final double collected;
  final double earned;

  const LocationEarnings({
    required this.artistId,
    this.locationId,
    this.collected = 0,
    this.earned = 0,
  });

  factory LocationEarnings.fromJson(Map<String, dynamic> json) =>
      LocationEarnings(
        artistId: json['artist_id'] as String,
        locationId: json['location_id'] as String?,
        collected: (json['collected'] as num?)?.toDouble() ?? 0,
        earned: (json['earned'] as num?)?.toDouble() ?? 0,
      );

  @override
  List<Object?> get props => [artistId, locationId, collected, earned];
}
