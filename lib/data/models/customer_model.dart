import 'package:equatable/equatable.dart';

class CustomerModel extends Equatable {
  final String? id;
  final String? studioId;
  final String name;
  final String? email;
  final String? phone;
  /// Free-form notes — seeded from the booking request's tattoo description
  /// when the customer is created via Inbox approval.
  final String? notes;
  /// Tattoo reference photo (tattoo-photos bucket), carried over from the
  /// booking request on approval.
  final String? photoPath;
  /// null = never opened in the customer detail view → shows the NEW badge.
  final DateTime? viewedAt;
  final DateTime? createdAt;

  const CustomerModel({
    this.id,
    this.studioId,
    required this.name,
    this.email,
    this.phone,
    this.notes,
    this.photoPath,
    this.viewedAt,
    this.createdAt,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      name: json['name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      notes: json['notes'] as String?,
      photoPath: json['photo_path'] as String?,
      viewedAt: json['viewed_at'] != null
          ? DateTime.parse(json['viewed_at'] as String).toLocal()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'name': name,
    };
    if (id != null) data['id'] = id;
    if (studioId != null) data['studio_id'] = studioId;
    if (email != null) data['email'] = email;
    if (phone != null) data['phone'] = phone;
    if (notes != null) data['notes'] = notes;
    if (photoPath != null) data['photo_path'] = photoPath;
    if (createdAt != null) data['created_at'] = createdAt!.toIso8601String();
    return data;
  }

  CustomerModel copyWith({
    String? id,
    String? studioId,
    String? name,
    String? email,
    String? phone,
    String? notes,
    String? photoPath,
    DateTime? viewedAt,
    DateTime? createdAt,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      studioId: studioId ?? this.studioId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      viewedAt: viewedAt ?? this.viewedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props =>
      [id, studioId, name, email, phone, notes, photoPath, viewedAt, createdAt];
}
