import 'package:equatable/equatable.dart';

import '../../core/enums/procedure.dart';

/// One line of a service's supply recipe (`service_supplies`): how many of
/// an inventory item one appointment uses. Deducted from stock when the
/// appointment is completed.
class ServiceSupply extends Equatable {
  final String inventoryId;
  final int quantity;

  const ServiceSupply({required this.inventoryId, required this.quantity});

  factory ServiceSupply.fromJson(Map<String, dynamic> json) => ServiceSupply(
        inventoryId: json['inventory_id'] as String,
        quantity: json['quantity'] as int,
      );

  Map<String, dynamic> toJson() =>
      {'inventory_id': inventoryId, 'quantity': quantity};

  @override
  List<Object?> get props => [inventoryId, quantity];
}

class ServiceModel extends Equatable {
  final String? id;
  final String? studioId;
  final String name;

  /// Varsayılan fiyat. Null = fiyat işe göre değişiyor; randevuda elle girilir.
  final double? price;

  final int? durationMinutes;

  /// Pasif hizmetler randevu seçiciye düşmez ama geçmiş randevularda kalır.
  final bool isActive;

  /// Seçilince randevunun işlem tipi de bu olur.
  final Procedure procedure;

  /// Supply recipe; empty when nothing is deducted.
  final List<ServiceSupply> supplies;

  final DateTime? createdAt;

  const ServiceModel({
    this.id,
    this.studioId,
    required this.name,
    this.price,
    this.durationMinutes,
    this.isActive = true,
    this.procedure = Procedure.tattoo,
    this.supplies = const [],
    this.createdAt,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      name: json['name'] as String,
      price: (json['price'] as num?)?.toDouble(),
      durationMinutes: json['duration_minutes'] as int?,
      isActive: json['is_active'] as bool? ?? true,
      procedure: Procedure.fromDbValue(json['procedure'] as String?),
      supplies: [
        for (final s in (json['service_supplies'] as List?) ?? const [])
          ServiceSupply.fromJson(s as Map<String, dynamic>),
      ],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// `studio_id` yok: kolon sunucuda `current_studio_id()` ile doluyor.
  /// Reçete ayrı yazılır (set_service_supplies).
  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'price': price,
        'duration_minutes': durationMinutes,
        'is_active': isActive,
        'procedure': procedure.dbValue,
      };

  ServiceModel copyWith({
    String? name,
    double? price,
    int? durationMinutes,
    bool? isActive,
    Procedure? procedure,
    List<ServiceSupply>? supplies,
  }) {
    return ServiceModel(
      id: id,
      studioId: studioId,
      name: name ?? this.name,
      price: price ?? this.price,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isActive: isActive ?? this.isActive,
      procedure: procedure ?? this.procedure,
      supplies: supplies ?? this.supplies,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props =>
      [id, studioId, name, price, durationMinutes, isActive, procedure, supplies, createdAt];
}
