import 'package:equatable/equatable.dart';

import '../../core/enums/payment_method.dart';
import 'payment_model.dart';

/// One end-of-day count (`day_closings`): what the system recorded per
/// payment method that day against what the owner actually counted.
class DayClosingModel extends Equatable {
  final String? id;

  /// Calendar day, time part ignored.
  final DateTime closingDate;

  /// System totals per method, snapshotted when the day was closed.
  final Map<PaymentMethod, double> expected;

  /// What was counted. A method missing here was not counted (a studio
  /// without a card terminal leaves card blank) and has no difference.
  final Map<PaymentMethod, double> counted;

  final String? note;
  final DateTime? createdAt;

  /// Branch whose till was counted; null = the whole studio (a studio
  /// without branches, or a closing from before branches existed).
  final String? locationId;

  const DayClosingModel({
    this.id,
    required this.closingDate,
    required this.expected,
    this.counted = const {},
    this.note,
    this.createdAt,
    this.locationId,
  });

  static const _columns = {
    PaymentMethod.cash: 'cash',
    PaymentMethod.card: 'card',
    PaymentMethod.bankTransfer: 'transfer',
  };

  /// Sums [payments] by method. Payments with no or an unknown method are
  /// left out: there is nothing to count them against.
  static Map<PaymentMethod, double> totalsByMethod(List<PaymentModel> payments) {
    final totals = {for (final m in PaymentMethod.values) m: 0.0};
    for (final p in payments) {
      final m = PaymentMethod.fromDbValue(p.paymentMethod);
      if (m != null) totals[m] = totals[m]! + p.amount;
    }
    return totals;
  }

  double expectedFor(PaymentMethod m) => expected[m] ?? 0;

  /// Counted minus expected; null when the method was not counted.
  double? differenceFor(PaymentMethod m) {
    final c = counted[m];
    return c == null ? null : c - expectedFor(m);
  }

  /// Sum of the differences of the counted methods.
  double get totalDifference => PaymentMethod.values
      .map(differenceFor)
      .whereType<double>()
      .fold(0, (a, b) => a + b);

  factory DayClosingModel.fromJson(Map<String, dynamic> json) {
    double? n(String key) => (json[key] as num?)?.toDouble();
    return DayClosingModel(
      id: json['id'] as String?,
      closingDate: DateTime.parse(json['closing_date'] as String),
      expected: {
        for (final e in _columns.entries) e.key: n('expected_${e.value}') ?? 0,
      },
      counted: {
        for (final e in _columns.entries)
          if (n('counted_${e.value}') != null) e.key: n('counted_${e.value}')!,
      },
      note: json['note'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
      locationId: json['location_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final d = closingDate;
    return {
      'closing_date':
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      for (final e in _columns.entries) ...{
        'expected_${e.value}': expectedFor(e.key),
        'counted_${e.value}': counted[e.key],
      },
      if (note != null && note!.isNotEmpty) 'note': note,
      if (locationId != null) 'location_id': locationId,
    };
  }

  @override
  List<Object?> get props => [id, closingDate, expected, counted, note, createdAt, locationId];
}
