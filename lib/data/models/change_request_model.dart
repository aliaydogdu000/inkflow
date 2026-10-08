import 'package:equatable/equatable.dart';

/// A request by a non-owner to change an appointment's date, duration or
/// price (`appointment_change_requests`). The owner approves or rejects it;
/// approval applies the change server-side in the same transaction.
class ChangeRequestModel extends Equatable {
  final String? id;
  final String appointmentId;

  /// auth.users id of whoever asked; matched to staff by `user_id`.
  final String? requestedBy;

  /// Only the fields being changed. A key with a null value means "clear".
  final Map<String, dynamic> changes;

  /// The same fields as they were when the request was made.
  final Map<String, dynamic> previous;

  final String? note;
  final String status; // 'pending' | 'approved' | 'rejected'
  final DateTime? createdAt;

  /// Joined for display: the appointment's customer name.
  final String? customerName;

  const ChangeRequestModel({
    this.id,
    required this.appointmentId,
    this.requestedBy,
    required this.changes,
    this.previous = const {},
    this.note,
    this.status = 'pending',
    this.createdAt,
    this.customerName,
  });

  static const dateKey = 'appointment_date';
  static const durationKey = 'duration_minutes';
  static const priceKey = 'price';

  bool get changesDate => changes.containsKey(dateKey);
  bool get changesDuration => changes.containsKey(durationKey);
  bool get changesPrice => changes.containsKey(priceKey);

  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.parse(v as String).toLocal();
  static double? _num(Object? v) => (v as num?)?.toDouble();
  static int? _int(Object? v) => (v as num?)?.toInt();

  DateTime? get newDate => _date(changes[dateKey]);
  DateTime? get oldDate => _date(previous[dateKey]);
  int? get newDuration => _int(changes[durationKey]);
  int? get oldDuration => _int(previous[durationKey]);
  double? get newPrice => _num(changes[priceKey]);
  double? get oldPrice => _num(previous[priceKey]);

  factory ChangeRequestModel.fromJson(Map<String, dynamic> json) {
    final appointment = json['appointments'] as Map<String, dynamic>?;
    final customer = appointment?['customers'] as Map<String, dynamic>?;
    return ChangeRequestModel(
      id: json['id'] as String?,
      appointmentId: json['appointment_id'] as String,
      requestedBy: json['requested_by'] as String?,
      changes: Map<String, dynamic>.from(json['changes'] as Map),
      previous: Map<String, dynamic>.from((json['previous'] as Map?) ?? const {}),
      note: json['note'] as String?,
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
      customerName: customer?['name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'appointment_id': appointmentId,
        'changes': changes,
        'previous': previous,
        if (note != null && note!.isNotEmpty) 'note': note,
      };

  @override
  List<Object?> get props =>
      [id, appointmentId, requestedBy, changes, previous, note, status, createdAt];
}
