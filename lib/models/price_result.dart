/// Represents a price quote from a real platform for a grocery item.
class PriceResult {
  final String platformId;
  final String platformName;
  final String productName; // e.g., "India Gate Basmati Rice 1 kg"
  final double price; // in ₹
  final double? mrp; // original MRP if discounted
  final double quantity; // in base unit (g, ml, units)
  final String displayQuantity; // e.g., "1 kg", "500 g", "5 kg"
  final String unit; // base unit: "g", "ml", "unit"
  final double pricePerUnit; // price per gram/ml/unit
  final bool inStock;
  final String imageUrl;
  final String productUrl; // deep link to product page
  final String brand;

  const PriceResult({
    required this.platformId,
    required this.platformName,
    required this.productName,
    required this.price,
    this.mrp,
    required this.quantity,
    required this.displayQuantity,
    required this.unit,
    required this.pricePerUnit,
    this.inStock = true,
    this.imageUrl = '',
    this.productUrl = '',
    this.brand = '',
  });

  /// Formatted price string.
  String get formattedPrice => '₹${price.toStringAsFixed(0)}';

  /// Formatted MRP string.
  String get formattedMrp => mrp != null ? '₹${mrp!.toStringAsFixed(0)}' : '';

  /// Discount percentage.
  int get discountPercent {
    if (mrp == null || mrp! <= price) return 0;
    return (((mrp! - price) / mrp!) * 100).round();
  }

  /// Formatted per-unit price string.
  String get formattedPerUnit {
    if (unit == 'unit' || unit == 'pack') {
      return '₹${pricePerUnit.toStringAsFixed(0)}/pc';
    }
    if (unit == 'g') {
      final perKg = pricePerUnit * 1000;
      if (perKg >= 1) {
        return '₹${perKg.toStringAsFixed(0)}/kg';
      }
      return '₹${pricePerUnit.toStringAsFixed(2)}/g';
    }
    if (unit == 'ml') {
      final perL = pricePerUnit * 1000;
      if (perL >= 1) {
        return '₹${perL.toStringAsFixed(0)}/L';
      }
      return '₹${pricePerUnit.toStringAsFixed(2)}/ml';
    }
    return '₹${pricePerUnit.toStringAsFixed(2)}/$unit';
  }

  factory PriceResult.fromJson(Map<String, dynamic> json) {
    return PriceResult(
      platformId: json['platform_id'] ?? '',
      platformName: json['platform_name'] ?? '',
      productName: json['product_name'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      mrp: json['mrp'] != null ? (json['mrp']).toDouble() : null,
      quantity: (json['quantity'] ?? 1).toDouble(),
      displayQuantity: json['display_quantity'] ?? '',
      unit: json['unit'] ?? 'unit',
      pricePerUnit: (json['price_per_unit'] ?? 0).toDouble(),
      inStock: json['in_stock'] ?? true,
      imageUrl: json['image_url'] ?? '',
      productUrl: json['product_url'] ?? '',
      brand: json['brand'] ?? '',
    );
  }
}
