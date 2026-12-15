import 'package:warunika/models/product.dart';

class Promo {
  const Promo({
    required this.code,
    required this.description,
    this.amount = 0,
    this.percent = 0,
  });

  final String code;
  final String description;
  final int amount;
  final int percent;

  int discountFor(int subtotal) {
    final value = percent > 0 ? (subtotal * percent / 100).round() : amount;
    return value > subtotal ? subtotal : value;
  }

  String get label => percent > 0 ? '-$percent%' : '-${rupiah(amount)}';
}

const promos = [
  Promo(
    code: 'HEMAT5RB',
    description: 'Potongan Langsung Rp 5.000',
    amount: 5000,
  ),
  Promo(code: 'KOPI10', description: 'Diskon 10% Semua Menu', percent: 10),
  Promo(
    code: 'MEMBERVIP',
    description: 'Member VIP Hemat Rp 8.000',
    amount: 8000,
  ),
];
