import 'package:equatable/equatable.dart';

/// What an inventory row is. The `dbValue` strings are what the
/// `inventory_category_check` constraint accepts.
enum InventoryCategory {
  /// Tattoo ink: lot number and expiry are required (REACH traceability).
  ink('ink'),

  /// Needles, gloves, film and the like: lot and expiry are optional.
  supply('supply'),

  /// Sold to customers over the counter (aftercare cream, film); has a
  /// sale price, and a sale takes it out of stock.
  product('product');

  const InventoryCategory(this.dbValue);

  final String dbValue;

  static InventoryCategory fromDbValue(String? value) => switch (value) {
        'supply' => supply,
        'product' => product,
        _ => ink,
      };
}

/// Stock level of an item whose quantity is tracked.
enum StockStatus { ok, low, out }

class InventoryModel extends Equatable {
  final String? id;
  final String? studioId;
  final String itemName;
  final String? brand;
  final String? lotNumber;
  final String? hexColor;
  final DateTime? expirationDate;
  final DateTime? openedDate;
  final bool isActive;
  final DateTime? createdAt;
  final InventoryCategory category;

  /// Units on hand. Null = not counted.
  final int? quantity;

  /// "Running low" threshold. Null = no warning.
  final int? minQuantity;

  /// Default unit price when sold (products only).
  final double? salePrice;

  const InventoryModel({
    this.id,
    this.studioId,
    required this.itemName,
    this.brand,
    this.lotNumber,
    this.hexColor,
    this.expirationDate,
    this.openedDate,
    this.isActive = true,
    this.createdAt,
    this.category = InventoryCategory.ink,
    this.quantity,
    this.minQuantity,
    this.salePrice,
  });

  /// Null when the quantity is not tracked. Low means at or below the
  /// minimum, so a minimum of 2 warns while two are still left.
  StockStatus? get stockStatus {
    final q = quantity;
    if (q == null) return null;
    if (q == 0) return StockStatus.out;
    final min = minQuantity;
    if (min != null && q <= min) return StockStatus.low;
    return StockStatus.ok;
  }

  factory InventoryModel.fromJson(Map<String, dynamic> json) {
    return InventoryModel(
      id: json['id'] as String?,
      studioId: json['studio_id'] as String?,
      itemName: json['item_name'] as String,
      brand: json['brand'] as String?,
      lotNumber: json['lot_number'] as String?,
      hexColor: json['hex_color'] as String?,
      expirationDate: json['expiration_date'] != null
          ? DateTime.parse(json['expiration_date'] as String)
          : null,
      openedDate: json['opened_date'] != null
          ? DateTime.parse(json['opened_date'] as String)
          : null,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      category: InventoryCategory.fromDbValue(json['category'] as String?),
      quantity: json['quantity'] as int?,
      minQuantity: json['min_quantity'] as int?,
      salePrice: (json['sale_price'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'item_name': itemName,
      'is_active': isActive,
      'category': category.dbValue,
      // Sent even when null, so an edit can stop tracking the quantity.
      'quantity': quantity,
      'min_quantity': minQuantity,
      'sale_price': salePrice,
    };
    if (id != null) data['id'] = id;
    if (studioId != null) data['studio_id'] = studioId;
    if (brand != null) data['brand'] = brand;
    if (lotNumber != null) data['lot_number'] = lotNumber;
    if (hexColor != null) data['hex_color'] = hexColor;
    if (expirationDate != null) {
      // For date fields without time, YYYY-MM-DD string is preferred, or use Iso8601String
      data['expiration_date'] =
          "${expirationDate!.year.toString().padLeft(4, '0')}-${expirationDate!.month.toString().padLeft(2, '0')}-${expirationDate!.day.toString().padLeft(2, '0')}";
    }
    if (openedDate != null) {
      data['opened_date'] =
          "${openedDate!.year.toString().padLeft(4, '0')}-${openedDate!.month.toString().padLeft(2, '0')}-${openedDate!.day.toString().padLeft(2, '0')}";
    }
    if (createdAt != null) data['created_at'] = createdAt!.toUtc().toIso8601String();
    return data;
  }

  InventoryModel copyWith({
    String? id,
    String? studioId,
    String? itemName,
    String? brand,
    String? lotNumber,
    String? hexColor,
    DateTime? expirationDate,
    DateTime? openedDate,
    bool? isActive,
    DateTime? createdAt,
    InventoryCategory? category,
    int? quantity,
    int? minQuantity,
    double? salePrice,
  }) {
    return InventoryModel(
      id: id ?? this.id,
      studioId: studioId ?? this.studioId,
      itemName: itemName ?? this.itemName,
      brand: brand ?? this.brand,
      lotNumber: lotNumber ?? this.lotNumber,
      hexColor: hexColor ?? this.hexColor,
      expirationDate: expirationDate ?? this.expirationDate,
      openedDate: openedDate ?? this.openedDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      minQuantity: minQuantity ?? this.minQuantity,
      salePrice: salePrice ?? this.salePrice,
    );
  }

  @override
  List<Object?> get props => [
        id,
        studioId,
        itemName,
        brand,
        lotNumber,
        hexColor,
        expirationDate,
        openedDate,
        isActive,
        createdAt,
        category,
        quantity,
        minQuantity,
        salePrice,
      ];
}
