import 'package:equatable/equatable.dart';

class AppointmentRequestModel extends Equatable {
  final String? id;
  final String? studioId;
  final String customerName;
  final String? customerEmail;
  final String? customerPhone;
  final String tattooDescription;
  final DateTime? preferredDate;
  final String status;
  final String? photoPath;

  /// Hangi kanaldan geldiği (instagram, whatsapp, qr…). Link ?src= ile
  /// etiketlenmediyse null.
  final String? source;
  final DateTime? createdAt;

  const AppointmentRequestModel({
    this.id,
    this.studioId,
    required this.customerName,
    this.customerEmail,
    this.customerPhone,
    required this.tattooDescription,
    this.preferredDate,
    this.status = 'pending',
    this.photoPath,
    this.source,
    this.createdAt,
  });

  factory AppointmentRequestModel.fromJson(Map<String, dynamic> json) {
    return AppointmentRequestModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      customerName: json['customer_name'] as String,
      customerEmail: json['customer_email'] as String?,
      customerPhone: json['customer_phone'] as String?,
      tattooDescription: json['tattoo_description'] as String,
      preferredDate: json['preferred_date'] != null
          ? DateTime.parse(json['preferred_date'] as String).toLocal()
          : null,
      status: json['status'] as String? ?? 'pending',
      photoPath: json['photo_path'] as String?,
      source: json['source'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'customer_name': customerName,
      'tattoo_description': tattooDescription,
      'status': status,
    };
    if (id != null) data['id'] = id;
    if (studioId != null) data['studio_id'] = studioId;
    if (customerEmail != null) data['customer_email'] = customerEmail;
    if (customerPhone != null) data['customer_phone'] = customerPhone;
    if (preferredDate != null) data['preferred_date'] = preferredDate!.toUtc().toIso8601String();
    if (createdAt != null) data['created_at'] = createdAt!.toUtc().toIso8601String();
    return data;
  }

  AppointmentRequestModel copyWith({
    String? id,
    String? studioId,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
    String? tattooDescription,
    DateTime? preferredDate,
    String? status,
    String? photoPath,
    String? source,
    DateTime? createdAt,
  }) {
    return AppointmentRequestModel(
      id: id ?? this.id,
      studioId: studioId ?? this.studioId,
      customerName: customerName ?? this.customerName,
      customerEmail: customerEmail ?? this.customerEmail,
      customerPhone: customerPhone ?? this.customerPhone,
      tattooDescription: tattooDescription ?? this.tattooDescription,
      preferredDate: preferredDate ?? this.preferredDate,
      status: status ?? this.status,
      photoPath: photoPath ?? this.photoPath,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        studioId,
        customerName,
        customerEmail,
        customerPhone,
        tattooDescription,
        preferredDate,
        status,
        photoPath, source,
        createdAt,
      ];
}
