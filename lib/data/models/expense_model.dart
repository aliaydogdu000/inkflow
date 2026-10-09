import 'package:equatable/equatable.dart';

import '../../core/enums/expense_category.dart';

class ExpenseModel extends Equatable {
  final String? id;
  final String? studioId;
  final ExpenseCategory category;
  final double amount;
  final String? description;
  final DateTime? expenseDate;
  final DateTime? createdAt;

  /// Branch the expense belongs to; null = shared by the whole studio.
  final String? locationId;

  const ExpenseModel({
    this.id,
    this.studioId,
    required this.category,
    required this.amount,
    this.description,
    this.expenseDate,
    this.createdAt,
    this.locationId,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      category: ExpenseCategory.fromDbValue(json['category'] as String?),
      amount: (json['amount'] as num).toDouble(),
      description: json['description'] as String?,
      expenseDate: json['expense_date'] != null
          ? DateTime.parse(json['expense_date'] as String).toLocal()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      locationId: json['location_id'] as String?,
    );
  }

  /// `studio_id` is left out on purpose — the column defaults to
  /// `current_studio_id()` server-side, the same way payments work.
  Map<String, dynamic> toJson() => {
        'category': category.dbValue,
        'amount': amount,
        if (description != null && description!.trim().isNotEmpty)
          'description': description!.trim(),
        if (expenseDate != null)
          'expense_date': expenseDate!.toUtc().toIso8601String(),
        if (locationId != null) 'location_id': locationId,
      };

  @override
  List<Object?> get props =>
      [id, studioId, category, amount, description, expenseDate, createdAt, locationId];
}
