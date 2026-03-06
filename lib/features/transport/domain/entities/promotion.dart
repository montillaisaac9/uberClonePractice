/// Promotion entity for the transport feature.
library;

/// Represents a promotional code/discount
class Promotion {
  final String id;
  final String code;
  final PromotionType type;
  final double value;
  final double? minFare;
  final double? maxDiscount;
  final DateTime? expiresAt;
  final bool isActive;

  const Promotion({
    required this.id,
    required this.code,
    required this.type,
    required this.value,
    this.minFare,
    this.maxDiscount,
    this.expiresAt,
    this.isActive = true,
  });

  /// Calculate the discount for a given fare
  double calculateDiscount(double fare) {
    if (!isActive) return 0;
    if (minFare != null && fare < minFare!) return 0;
    
    double discount;
    if (type == PromotionType.percentage) {
      discount = fare * (value / 100);
    } else {
      discount = value;
    }
    
    // Apply max discount cap if exists
    if (maxDiscount != null && discount > maxDiscount!) {
      discount = maxDiscount!;
    }
    
    return discount;
  }

  /// Get the discounted fare
  double applyTo(double fare) {
    return fare - calculateDiscount(fare);
  }

  /// Check if the promotion is expired
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Display string for the discount
  String get displayValue {
    if (type == PromotionType.percentage) {
      return '${value.toInt()}%';
    } else {
      return '\$${value.toStringAsFixed(2)}';
    }
  }
}

/// Type of promotion
enum PromotionType {
  percentage,
  fixedAmount,
}
