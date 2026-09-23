import 'package:equatable/equatable.dart';

class ServiceModel extends Equatable {
  final String? id;
  final String? studioId;
  final String name;

  /// Varsayılan fiyat. Null = fiyat işe göre değişiyor; randevuda elle girilir.
  final double? price;

  final int? durationMinutes;

  /// Pasif hizmetler randevu seçiciye düşmez ama geçmiş randevularda kalır.
  final bool isActive;

  final DateTime? createdAt;

  const ServiceModel({
    this.id,
    this.studioId,
    required this.name,
    this.price,
    this.durationMinutes,
    this.isActive = true,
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
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// `studio_id` yok: kolon sunucuda `current_studio_id()` ile doluyor.
  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'price': price,
        'duration_minutes': durationMinutes,
        'is_active': isActive,
      };

  ServiceModel copyWith({
    String? name,
    double? price,
    int? durationMinutes,
    bool? isActive,
  }) {
    return ServiceModel(
      id: id,
      studioId: studioId,
      name: name ?? this.name,
      price: price ?? this.price,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props =>
      [id, studioId, name, price, durationMinutes, isActive, createdAt];
}
