import 'package:equatable/equatable.dart';

/// A branch of the studio (`locations`). A studio without any keeps working
/// exactly as before; branch pickers only appear once one exists.
class LocationModel extends Equatable {
  final String? id;
  final String name;
  final String? address;
  final bool isActive;

  const LocationModel({
    this.id,
    required this.name,
    this.address,
    this.isActive = true,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) => LocationModel(
        id: json['id'] as String?,
        name: json['name'] as String,
        address: json['address'] as String?,
        isActive: json['is_active'] as bool? ?? true,
      );

  /// `studio_id` comes from current_studio_id() on the server.
  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'address': (address?.trim().isEmpty ?? true) ? null : address!.trim(),
        'is_active': isActive,
      };

  LocationModel copyWith({String? name, String? address, bool? isActive}) =>
      LocationModel(
        id: id,
        name: name ?? this.name,
        address: address ?? this.address,
        isActive: isActive ?? this.isActive,
      );

  @override
  List<Object?> get props => [id, name, address, isActive];
}
