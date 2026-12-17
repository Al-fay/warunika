import 'package:warunika/models/product.dart';

enum PromoType { percent, amount }

class Promo {
  const Promo({
    required this.id,
    required this.code,
    required this.type,
    required this.value,
    this.description = '',
    this.minPurchase = 0,
    this.maxDiscount,
    this.isActive = true,
  });

  final String id;
  final String code;
  final String description;
  final PromoType type;
  final int value;
  final int minPurchase;
  final int? maxDiscount;
  final bool isActive;

  bool isApplicable(int subtotal) => isActive && subtotal >= minPurchase;

  int amountFor(int subtotal) {
    var discount = type == PromoType.percent
        ? (subtotal * value + 50) ~/ 100
        : value;

    final cap = maxDiscount;
    if (type == PromoType.percent && cap != null && discount > cap) {
      discount = cap;
    }
    return discount > subtotal ? subtotal : discount;
  }

  int discountFor(int subtotal) =>
      isApplicable(subtotal) ? amountFor(subtotal) : 0;

  String get label =>
      type == PromoType.percent ? '-$value%' : '-${rupiah(value)}';

  String get summary => [
    if (description.isNotEmpty) description,
    if (minPurchase > 0) 'Min. belanja ${rupiah(minPurchase)}',
    if (type == PromoType.percent && (maxDiscount ?? 0) > 0)
      'Maks. ${rupiah(maxDiscount!)}',
  ].join(' • ');

  String? validate() {
    if (!RegExp(r'^[A-Za-z0-9_-]{2,20}$').hasMatch(code)) {
      return 'Kode 2-20 karakter: huruf, angka, - atau _';
    }
    if (value <= 0) return 'Nilai diskon harus lebih dari 0';
    if (type == PromoType.percent && value > 100) return 'Persen maksimal 100';
    final cap = maxDiscount;
    if (cap != null && cap <= 0) return 'Batas maksimal harus lebih dari 0';
    return null;
  }

  factory Promo.fromMap(Map<String, Object?> map) {
    return Promo(
      id: map['id'] as String,
      code: map['code'] as String,
      description: map['description'] as String,
      type: PromoType.values.asNameMap()[map['type']] ?? PromoType.amount,
      value: map['value'] as int,
      minPurchase: map['min_purchase'] as int,
      maxDiscount: map['max_discount'] as int?,
      isActive: (map['is_active'] as int) == 1,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'code': code,
    'description': description,
    'type': type.name,
    'value': value,
    'min_purchase': minPurchase,
    'max_discount': type == PromoType.percent ? maxDiscount : null,
    'is_active': isActive ? 1 : 0,
  };
}
