/// Payment method data model.
library;

import '../../domain/entities/payment_method.dart';

/// Payment method model for API communication
class PaymentMethodModel {
  final String id;
  final String name;
  final String type;
  final double? balance;
  final String? last4;
  final String? brand;
  final bool isDefault;

  const PaymentMethodModel({
    required this.id,
    required this.name,
    required this.type,
    this.balance,
    this.last4,
    this.brand,
    this.isDefault = false,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodModel(
      id: (json['id'] ?? json['type'] ?? 'unknown') as String,
      name: json['name'] as String,
      type: json['type'] as String,
      balance: (json['balance'] as num?)?.toDouble(),
      last4: json['last4'] as String?,
      brand: json['brand'] as String?,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      if (balance != null) 'balance': balance,
      if (last4 != null) 'last4': last4,
      if (brand != null) 'brand': brand,
      'isDefault': isDefault,
    };
  }

  PaymentMethod toEntity() {
    return PaymentMethod(
      id: id,
      name: name,
      type: _parseType(type),
      balance: balance,
      last4: last4,
      brand: brand,
      isDefault: isDefault,
    );
  }

  static PaymentMethodType _parseType(String type) {
    switch (type.toLowerCase()) {
      case 'wallet':
        return PaymentMethodType.wallet;
      case 'cash':
        return PaymentMethodType.cash;
      case 'card':
        return PaymentMethodType.card;
      case 'mobile_payment':
        return PaymentMethodType.mobilePayment;
      default:
        return PaymentMethodType.cash;
    }
  }
}
