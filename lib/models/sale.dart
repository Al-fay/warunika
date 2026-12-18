import 'dart:convert';

class SaleItem {
  const SaleItem({
    required this.productName,
    required this.unitPrice,
    required this.qty,
    required this.options,
  });

  final String productName;
  final int unitPrice;
  final int qty;
  final List<String> options;

  int get total => unitPrice * qty;

  factory SaleItem.fromMap(Map<String, Object?> map) {
    // Data rusak tidak boleh membuat layar riwayat crash
    List<String> options = const [];
    try {
      options = (jsonDecode(map['options_json'] as String) as List)
          .cast<String>();
    } catch (_) {}

    return SaleItem(
      productName: map['product_name'] as String,
      unitPrice: map['unit_price'] as int,
      qty: map['qty'] as int,
      options: options,
    );
  }
}

class Sale {
  const Sale({
    required this.id,
    required this.createdAt,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.service,
    required this.tax,
    required this.total,
    required this.paymentMethod,
    required this.paid,
    required this.change,
    this.discountLabel,
    this.serviceLabel,
    this.taxLabel,
    this.status = 'completed',
    this.voidedAt,
  });

  final String id;
  final DateTime createdAt;
  final List<SaleItem> items;
  final int subtotal;
  final int discount;
  final String? discountLabel;
  final int service;
  final String? serviceLabel;
  final int tax;
  final String? taxLabel;
  final int total;
  final String paymentMethod;
  final int paid;
  final int change;
  final String status;
  final DateTime? voidedAt;

  bool get isVoid => status == 'void';

  String get shortId => '#${id.substring(0, 8).toUpperCase()}';

  factory Sale.fromMap(Map<String, Object?> map, List<SaleItem> items) {
    final voided = map['voided_at'] as String?;

    return Sale(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      items: items,
      subtotal: map['subtotal'] as int,
      discount: map['discount'] as int,
      discountLabel: map['discount_label'] as String?,
      service: (map['service'] as int?) ?? 0,
      serviceLabel: map['service_label'] as String?,
      tax: map['tax'] as int,
      taxLabel: map['tax_label'] as String?,
      total: map['total'] as int,
      paymentMethod: map['payment_method'] as String,
      paid: map['paid'] as int,
      change: map['change_amount'] as int,
      status: map['status'] as String,
      voidedAt: voided == null ? null : DateTime.parse(voided).toLocal(),
    );
  }
}
