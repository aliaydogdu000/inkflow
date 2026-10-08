import 'package:equatable/equatable.dart';

/// One row of `audit_log`: who inserted, changed or deleted a money record,
/// and what it looked like before and after.
class AuditEntry extends Equatable {
  final int id;
  final String tableName; // payments | expenses | artist_payouts | day_closings
  final String? recordId;
  final String action; // insert | update | delete
  final Map<String, dynamic>? oldData;
  final Map<String, dynamic>? newData;

  /// auth.users id; null for server jobs.
  final String? actor;
  final DateTime createdAt;

  const AuditEntry({
    required this.id,
    required this.tableName,
    this.recordId,
    required this.action,
    this.oldData,
    this.newData,
    this.actor,
    required this.createdAt,
  });

  /// The row as it is now, or as it was when deleted.
  Map<String, dynamic> get data => newData ?? oldData ?? const {};

  factory AuditEntry.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? map(Object? v) =>
        v == null ? null : Map<String, dynamic>.from(v as Map);
    return AuditEntry(
      id: (json['id'] as num).toInt(),
      tableName: json['table_name'] as String,
      recordId: json['record_id'] as String?,
      action: json['action'] as String,
      oldData: map(json['old_data']),
      newData: map(json['new_data']),
      actor: json['actor'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  @override
  List<Object?> get props =>
      [id, tableName, recordId, action, oldData, newData, actor, createdAt];
}
