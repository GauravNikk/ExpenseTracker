import 'package:equatable/equatable.dart';

class ReceiptItem extends Equatable {
  final String name;
  final double price;
  final int? quantity;

  const ReceiptItem({
    required this.name,
    required this.price,
    this.quantity,
  });

  @override
  List<Object?> get props => [name, price, quantity];
}

class ReceiptData extends Equatable {
  final String? merchantName;
  final DateTime? date;
  final double? total;
  final List<ReceiptItem> items;
  final double? tax;
  final double? subtotal;
  final String? currency;
  final String? paymentMethod;

  const ReceiptData({
    this.merchantName,
    this.date,
    this.total,
    this.items = const [],
    this.tax,
    this.subtotal,
    this.currency,
    this.paymentMethod,
  });

  bool get isValid => total != null && total! > 0;

  @override
  List<Object?> get props => [
    merchantName,
    date,
    total,
    items,
    tax,
    subtotal,
    currency,
    paymentMethod,
  ];

  ReceiptData copyWith({
    String? merchantName,
    DateTime? date,
    double? total,
    List<ReceiptItem>? items,
    double? tax,
    double? subtotal,
    String? currency,
    String? paymentMethod,
  }) {
    return ReceiptData(
      merchantName: merchantName ?? this.merchantName,
      date: date ?? this.date,
      total: total ?? this.total,
      items: items ?? this.items,
      tax: tax ?? this.tax,
      subtotal: subtotal ?? this.subtotal,
      currency: currency ?? this.currency,
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }
}