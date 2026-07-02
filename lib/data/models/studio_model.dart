import 'package:equatable/equatable.dart';

class StudioModel extends Equatable {
  final String id;
  final String name;
  final String? address;
  final String? phone;
  final String subscriptionStatus; // 'trial', 'active', 'expired', 'cancelled'
  final DateTime? trialEndsAt;
  final DateTime? subscriptionExpiresAt;
  final DateTime? createdAt;

  const StudioModel({
    required this.id,
    required this.name,
    this.address,
    this.phone,
    this.subscriptionStatus = 'trial',
    this.trialEndsAt,
    this.subscriptionExpiresAt,
    this.createdAt,
  });

  factory StudioModel.fromJson(Map<String, dynamic> json) {
    return StudioModel(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      subscriptionStatus: json['subscription_status'] as String? ?? 'trial',
      trialEndsAt: json['trial_ends_at'] != null
          ? DateTime.parse(json['trial_ends_at'] as String).toLocal()
          : null,
      subscriptionExpiresAt: json['subscription_expires_at'] != null
          ? DateTime.parse(json['subscription_expires_at'] as String).toLocal()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  /// Only client-editable columns; subscription fields are server-owned.
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'name': name,
    };
    if (address != null) data['address'] = address;
    if (phone != null) data['phone'] = phone;
    return data;
  }

  StudioModel copyWith({
    String? id,
    String? name,
    String? address,
    String? phone,
    String? subscriptionStatus,
    DateTime? trialEndsAt,
    DateTime? subscriptionExpiresAt,
    DateTime? createdAt,
  }) {
    return StudioModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      trialEndsAt: trialEndsAt ?? this.trialEndsAt,
      subscriptionExpiresAt: subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        address,
        phone,
        subscriptionStatus,
        trialEndsAt,
        subscriptionExpiresAt,
        createdAt,
      ];
}
