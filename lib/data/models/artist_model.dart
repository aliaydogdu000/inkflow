import 'package:equatable/equatable.dart';

class ArtistModel extends Equatable {
  final String? id;
  final String? userId;
  final String? studioId;
  final String name;
  final String? email;
  final String role; // 'owner' | 'artist'
  final String status; // 'invited' | 'active'
  final Map<String, dynamic> workingHours;

  /// Yüzde, 0-100. Yalnızca sahip değiştirebilir ve bu sunucu tarafında
  /// zorlanıyor: kolon `grant update` listesinde yok, güncelleme yalnızca
  /// update_artist_commission RPC'si üzerinden yapılabiliyor.
  final double commissionRate;

  final DateTime? createdAt;

  const ArtistModel({
    this.id,
    this.userId,
    this.studioId,
    required this.name,
    this.email,
    this.role = 'artist',
    this.status = 'active',
    this.workingHours = const {},
    this.commissionRate = 0,
    this.createdAt,
  });

  bool get isOwner => role == 'owner';
  bool get isInvited => status == 'invited';

  factory ArtistModel.fromJson(Map<String, dynamic> json) {
    return ArtistModel(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      studioId: json['studio_id'] as String?,
      name: json['name'] as String,
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'artist',
      status: json['status'] as String? ?? 'active',
      workingHours: (json['working_hours'] as Map<String, dynamic>?) ?? const {},
      commissionRate: (json['commission_rate'] as num?)?.toDouble() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Only self-editable columns — role/status/email are owner/system-managed
  /// via RPCs (invite_artist / update_artist_role), never a plain UPDATE.
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'working_hours': workingHours,
    };
  }

  ArtistModel copyWith({
    String? id,
    String? userId,
    String? studioId,
    String? name,
    String? email,
    String? role,
    String? status,
    Map<String, dynamic>? workingHours,
    DateTime? createdAt,
  }) {
    return ArtistModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      studioId: studioId ?? this.studioId,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      status: status ?? this.status,
      workingHours: workingHours ?? this.workingHours,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props =>
      [id, userId, studioId, name, email, role, status, workingHours, createdAt];
}
