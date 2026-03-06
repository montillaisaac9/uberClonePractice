/// Payment method entity.
library;

/// Type of payment methods
enum PaymentMethodType {
  wallet,
  cash,
  card,
  mobilePayment,
}

/// Represents a user payment method
class PaymentMethod {
  final String id;
  final String name;
  final PaymentMethodType type;
  final double? balance; // For wallet
  final String? last4; // For card
  final String? brand; // For card
  final bool isDefault;

  const PaymentMethod({
    required this.id,
    required this.name,
    required this.type,
    this.balance,
    this.last4,
    this.brand,
    this.isDefault = false,
  });

  /// Check if it's a card
  bool get isCard => type == PaymentMethodType.card;

  /// Check if it's the YaVoy wallet
  bool get isWallet => type == PaymentMethodType.wallet;

  /// Check if it has sufficient balance (for wallet)
  bool hasSufficientBalance(double amount) {
    if (!isWallet) return true;
    return (balance ?? 0) >= amount;
  }
}
