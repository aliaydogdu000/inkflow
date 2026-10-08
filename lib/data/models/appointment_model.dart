import 'package:equatable/equatable.dart';

import 'customer_model.dart';
import 'consent_form_model.dart';
import 'inventory_model.dart';
import 'payment_model.dart';

class AppointmentModel extends Equatable {
  final String? id;
  final String? studioId;
  final String? artistId;
  final String customerId;
  final DateTime appointmentDate;
  final String status; // 'pending', 'confirmed', 'cancelled', 'completed', 'no_show'
  final String? notes;

  /// Bu randevu için anlaşılan toplam tutar.
  /// Null = henüz konuşulmadı; 0 ise "ücretsiz" demek, ikisi aynı şey değil.
  final double? price;

  /// Katalogdaki hizmete bağ. Hizmet silinirse null olur; tutar zaten
  /// [price]'a kopyalandığı için geçmiş randevu bozulmaz.
  final String? serviceId;
  /// Storage path of the single tattoo reference photo (tattoo-photos bucket).
  final String? photoPath;
  final DateTime? createdAt;
  final CustomerModel? customer; // nested join mapping
  final List<ConsentFormModel>? consentForms; // nested join mapping
  final List<InventoryModel>? inks; // nested join mapping from appointment_inks
  final List<PaymentModel>? payments; // nested join mapping

  const AppointmentModel({
    this.id,
    this.studioId,
    this.artistId,
    required this.customerId,
    required this.appointmentDate,
    this.status = 'pending',
    this.notes,
    this.price,
    this.serviceId,
    this.photoPath,
    this.createdAt,
    this.customer,
    this.consentForms,
    this.inks,
    this.payments,
  });

  /// Single payment badge for the calendar card.
  ///
  /// When an agreed [price] exists the amounts decide: 'paid' once the
  /// payments cover it, 'deposit' when only deposits were taken, 'partial'
  /// otherwise. Payment types alone used to decide, so a 500 "full" payment
  /// on a 4.000 job showed "Paid" while the customer still owed 3.500.
  /// Without a price only the types are known: 'paid' when any non-deposit
  /// payment exists. 'unpaid' when there are none (or they weren't joined).
  String get paymentStatus {
    final list = payments;
    if (list == null || list.isEmpty) return 'unpaid';
    final onlyDeposits = list.every((p) => p.paymentType == 'deposit');
    final total = price;
    if (total != null && total > 0) {
      if (paidTotal! >= total) return 'paid';
      return onlyDeposits ? 'deposit' : 'partial';
    }
    return onlyDeposits ? 'deposit' : 'paid';
  }

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    return AppointmentModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      artistId: json['artist_id'] as String?,
      customerId: json['customer_id'] as String,
      appointmentDate: DateTime.parse(json['appointment_date'] as String).toLocal(),
      status: json['status'] as String? ?? 'pending',
      notes: json['notes'] as String?,
      price: (json['price'] as num?)?.toDouble(),
      serviceId: json['service_id'] as String?,
      photoPath: json['photo_path'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      customer: json['customers'] != null
          ? CustomerModel.fromJson(json['customers'] as Map<String, dynamic>)
          : null,
      consentForms: json['consent_forms'] != null
          ? (json['consent_forms'] as List).map((e) => ConsentFormModel.fromJson(e as Map<String, dynamic>)).toList()
          : null,
      inks: json['appointment_inks'] != null
          ? (json['appointment_inks'] as List)
              .map((e) => e['inventory'] != null ? InventoryModel.fromJson(e['inventory'] as Map<String, dynamic>) : null)
              .whereType<InventoryModel>()
              .toList()
          : null,
      payments: json['payments'] != null
          ? (json['payments'] as List)
              .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  /// Bu randevuya karşılık toplanan tutar. `payments` join'i yüklenmemişse
  /// null döner — 0 döndürmek "hiç ödenmedi" ile "bilmiyoruz"u karıştırırdı.
  double? get paidTotal =>
      payments?.fold<double>(0, (sum, p) => sum + p.amount);

  /// Kalan borç. Fiyat konuşulmamışsa veya ödemeler yüklenmemişse null.
  double? get balanceDue {
    final total = price;
    final paid = paidTotal;
    if (total == null || paid == null) return null;
    final remaining = total - paid;
    return remaining > 0 ? remaining : 0;
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'customer_id': customerId,
      'appointment_date': appointmentDate.toUtc().toIso8601String(),
      'status': status,
    };
    if (id != null) data['id'] = id;
    if (studioId != null) data['studio_id'] = studioId;
    if (artistId != null) data['artist_id'] = artistId;
    if (notes != null) data['notes'] = notes;
    if (price != null) data['price'] = price;
    if (serviceId != null) data['service_id'] = serviceId;
    if (photoPath != null) data['photo_path'] = photoPath;
    if (createdAt != null) data['created_at'] = createdAt!.toUtc().toIso8601String();
    return data;
  }

  AppointmentModel copyWith({
    String? id,
    String? studioId,
    String? artistId,
    String? customerId,
    DateTime? appointmentDate,
    String? status,
    String? notes,
    double? price,
    String? serviceId,
    String? photoPath,
    DateTime? createdAt,
    CustomerModel? customer,
    List<ConsentFormModel>? consentForms,
    List<InventoryModel>? inks,
    List<PaymentModel>? payments,
  }) {
    return AppointmentModel(
      id: id ?? this.id,
      studioId: studioId ?? this.studioId,
      artistId: artistId ?? this.artistId,
      customerId: customerId ?? this.customerId,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      price: price ?? this.price,
      serviceId: serviceId ?? this.serviceId,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt ?? this.createdAt,
      customer: customer ?? this.customer,
      consentForms: consentForms ?? this.consentForms,
      inks: inks ?? this.inks,
      payments: payments ?? this.payments,
    );
  }

  @override
  List<Object?> get props => [
        id,
        studioId,
        artistId,
        customerId,
        appointmentDate,
        status,
        notes,
        price,
        serviceId,
        photoPath,
        createdAt,
        customer,
        consentForms,
        inks,
        payments,
      ];
}
