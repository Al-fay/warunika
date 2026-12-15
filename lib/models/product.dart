class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.stock,
    this.imageUrl,
    this.barcode,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final int price;
  final int stock;
  final String? imageUrl;
  final String? barcode;
}

class CartItem {
  CartItem({
    required this.product,
    required this.unitPrice,
    required this.options,
    this.qty = 1,
  });

  final Product product;
  final int unitPrice;
  final List<String> options;
  int qty;

  int get total => unitPrice * qty;

  bool sameAs(CartItem other) =>
      product.id == other.product.id &&
      unitPrice == other.unitPrice &&
      options.join('|') == other.options.join('|');
}

String rupiah(int value) {
  final digits = value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $digits';
}

extension CartTotals on List<CartItem> {
  int get subtotal => fold(0, (sum, e) => sum + e.total);
  int get tax => (subtotal * 0.1).round();
  int get grandTotal => subtotal + tax;
}
