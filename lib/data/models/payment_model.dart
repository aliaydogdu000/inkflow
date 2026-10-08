import 'package:equatable/equatable.dart';

class PaymentModel extends Equatable {
  final String? id;
  final String? studioId;
  final String? appointmentId;
  final String? customerId;
  final double amount;
  final String? paymentType; // 'full', 'deposit'
  final String? paymentMethod; // 'cash', 'credit_card', etc.
  final DateTime? paymentDate;
  final DateTime? createdAt;

  /// Over-the-counter sale: what was sold and how many. A sale has no
  /// appointment, so it never counts towards an artist's earnings.
  final String? productId;
  final String? productName;
  final int? quantity;

  /// Branch; copied from the appointment by a trigger when not sent.
  final String? locationId;

  bool get isProductSale => productName != null;

  const PaymentModel({
    this.id,
    this.studioId,
    this.appointmentId,
    this.customerId,
    required this.amount,
    this.paymentType = 'full',
    this.paymentMethod,
    this.paymentDate,
    this.createdAt,
    this.productId,
    this.productName,
    this.quantity,
    this.locationId,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      appointmentId: json['appointment_id'] as String?,
      customerId: json['customer_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      paymentType: json['payment_type'] as String?,
      paymentMethod: json['payment_method'] as String?,
      paymentDate: json['payment_date'] != null
          ? DateTime.parse(json['payment_date'] as String).toLocal()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      productId: json['product_id'] as String?,
      productName: json['product_name'] as String?,
      quantity: json['quantity'] as int?,
      locationId: json['location_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'amount': amount,
    };
    if (id != null) data['id'] = id;
    if (studioId != null) data['studio_id'] = studioId;
    if (appointmentId != null) data['appointment_id'] = appointmentId;
    if (customerId != null) data['customer_id'] = customerId;
    if (paymentType != null) data['payment_type'] = paymentType;
    if (paymentMethod != null) data['payment_method'] = paymentMethod;
    if (paymentDate != null) data['payment_date'] = paymentDate!.toUtc().toIso8601String();
    if (createdAt != null) data['created_at'] = createdAt!.toUtc().toIso8601String();
    if (productId != null) data['product_id'] = productId;
    if (productName != null) data['product_name'] = productName;
    if (quantity != null) data['quantity'] = quantity;
    if (locationId != null) data['location_id'] = locationId;
    return data;
  }

  PaymentModel copyWith({
    String? id,
    String? studioId,
    String? appointmentId,
    String? customerId,
    double? amount,
    String? paymentType,
    String? paymentMethod,
    DateTime? paymentDate,
    DateTime? createdAt,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      studioId: studioId ?? this.studioId,
      appointmentId: appointmentId ?? this.appointmentId,
      customerId: customerId ?? this.customerId,
      amount: amount ?? this.amount,
      paymentType: paymentType ?? this.paymentType,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentDate: paymentDate ?? this.paymentDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        studioId,
        appointmentId,
        customerId,
        amount,
        paymentType,
        paymentMethod,
        paymentDate,
        createdAt,
        productId,
        productName,
        quantity,
        locationId,
      ];
}
