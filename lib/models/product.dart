class Product {
  const Product({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.category,
    required this.price,
    required this.stock,
    this.description = '',
    this.imageUrl,
    this.barcode,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String description;
  final String categoryId;
  final String category;
  final int price;
  final int stock;
  final String? imageUrl;
  final String? barcode;
  final bool isActive;

  factory Product.fromMap(Map<String, Object?> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      categoryId: map['category_id'] as String,
      category: map['category_name'] as String,
      price: map['price'] as int,
      stock: map['stock'] as int,
      description: map['description'] as String,
      barcode: map['barcode'] as String?,
      imageUrl: map['image_url'] as String?,
      isActive: (map['is_active'] as int? ?? 1) == 1,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'description': description,
    'category_id': categoryId,
    'price': price,
    'stock': stock,
    'barcode': barcode,
    'image_url': imageUrl,
    'is_active': isActive ? 1 : 0,
  };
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
