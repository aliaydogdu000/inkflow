import 'package:equatable/equatable.dart';

class CustomerModel extends Equatable {
  final String? id;
  final String? studioId;
  final String name;
  final String? email;
  final String? phone;
  final DateTime? createdAt;

  const CustomerModel({
    this.id,
    this.studioId,
    required this.name,
    this.email,
    this.phone,
    this.createdAt,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      name: json['name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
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
    if (createdAt != null) data['created_at'] = createdAt!.toIso8601String();
    return data;
  }

  CustomerModel copyWith({
    String? id,
    String? studioId,
    String? name,
    String? email,
    String? phone,
    DateTime? createdAt,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      studioId: studioId ?? this.studioId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, studioId, name, email, phone, createdAt];
}
