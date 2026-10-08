import 'package:equatable/equatable.dart';

import '../../core/enums/app_currency.dart';

class StudioModel extends Equatable {
  final String id;
  final String name;
  final String? address;
  final String? phone;
  final AppCurrency currency;
  /// Server-generated, immutable from the client (no column grant) — used
  /// to build the public booking link (`?studio=<slug>`).
  final String slug;
  final String subscriptionStatus; // 'trial', 'active', 'expired', 'cancelled'
  final DateTime? trialEndsAt;
  final DateTime? subscriptionExpiresAt;
  final DateTime? createdAt;

  /// When true, staff who are not owners request changes to an
  /// appointment's date, duration and price instead of making them; the
  /// owner approves. Enforced server-side; changed only through the
  /// owner-only set_change_approval RPC, never through toJson.
  final bool requireChangeApproval;

  const StudioModel({
    required this.id,
    required this.name,
    this.address,
    this.phone,
    this.currency = AppCurrency.tryLira,
    this.slug = '',
    this.subscriptionStatus = 'trial',
    this.trialEndsAt,
    this.subscriptionExpiresAt,
    this.createdAt,
    this.requireChangeApproval = true,
  });

  factory StudioModel.fromJson(Map<String, dynamic> json) {
    return StudioModel(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      currency: AppCurrency.fromCode(json['currency'] as String?),
      slug: json['slug'] as String? ?? '',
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
      requireChangeApproval: json['require_change_approval'] as bool? ?? true,
    );
  }

  /// Only client-editable columns; subscription fields are server-owned.
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'name': name,
      'currency': currency.code,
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
    AppCurrency? currency,
    String? slug,
    String? subscriptionStatus,
    DateTime? trialEndsAt,
    DateTime? subscriptionExpiresAt,
    DateTime? createdAt,
    bool? requireChangeApproval,
  }) {
    return StudioModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      currency: currency ?? this.currency,
      slug: slug ?? this.slug,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      trialEndsAt: trialEndsAt ?? this.trialEndsAt,
      subscriptionExpiresAt: subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      createdAt: createdAt ?? this.createdAt,
      requireChangeApproval: requireChangeApproval ?? this.requireChangeApproval,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        address,
        phone,
        currency,
        slug,
        subscriptionStatus,
        trialEndsAt,
        subscriptionExpiresAt,
        createdAt,
        requireChangeApproval,
      ];
}
