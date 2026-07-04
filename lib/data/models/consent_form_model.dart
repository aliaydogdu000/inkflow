import 'package:equatable/equatable.dart';

class ConsentFormModel extends Equatable {
  final String? id;
  final String? studioId;
  final String? customerId;
  final String? appointmentId;

  /// Which built-in template this form was filled from:
  /// 'intake' | 'guardian' | 'photo_release' | 'aftercare'.
  /// Kept as a plain string here — the typed enum lives with the template
  /// definitions (features/consent_forms/templates/form_templates.dart) so
  /// the data layer stays dumb. Pre-template rows default to 'intake'
  /// (the old fixed form WAS the intake/health form).
  final String formType;
  final Map<String, dynamic> formData;
  final String? signaturePath;
  final DateTime? createdAt;

  const ConsentFormModel({
    this.id,
    this.studioId,
    this.customerId,
    this.appointmentId,
    this.formType = 'intake',
    required this.formData,
    this.signaturePath,
    this.createdAt,
  });

  factory ConsentFormModel.fromJson(Map<String, dynamic> json) {
    return ConsentFormModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      customerId: json['customer_id'] as String?,
      appointmentId: json['appointment_id'] as String?,
      formType: json['form_type'] as String? ?? 'intake',
      formData: json['form_data'] as Map<String, dynamic>? ?? {},
      signaturePath: json['signature_path'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'form_data': formData,
      'form_type': formType,
    };
    if (id != null) data['id'] = id;
    if (studioId != null) data['studio_id'] = studioId;
    if (customerId != null) data['customer_id'] = customerId;
    if (appointmentId != null) data['appointment_id'] = appointmentId;
    if (signaturePath != null) data['signature_path'] = signaturePath;
    if (createdAt != null) data['created_at'] = createdAt!.toUtc().toIso8601String();
    return data;
  }

  ConsentFormModel copyWith({
    String? id,
    String? studioId,
    String? customerId,
    String? appointmentId,
    String? formType,
    Map<String, dynamic>? formData,
    String? signaturePath,
    DateTime? createdAt,
  }) {
    return ConsentFormModel(
      id: id ?? this.id,
      studioId: studioId ?? this.studioId,
      customerId: customerId ?? this.customerId,
      appointmentId: appointmentId ?? this.appointmentId,
      formType: formType ?? this.formType,
      formData: formData ?? this.formData,
      signaturePath: signaturePath ?? this.signaturePath,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        studioId,
        customerId,
        appointmentId,
        formType,
        formData,
        signaturePath,
        createdAt,
      ];
}
