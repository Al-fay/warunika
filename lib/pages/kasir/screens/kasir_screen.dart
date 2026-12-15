import 'package:material_ui/material_ui.dart';
import 'package:warunika/core/widgets/global_app_bar.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/kasir/screens/payment_screen.dart';
import 'package:warunika/pages/kasir/widgets/cart_sheet.dart';
import 'package:warunika/pages/kasir/widgets/category_tabs.dart';
import 'package:warunika/pages/kasir/widgets/cart_bar.dart';
import 'package:warunika/pages/kasir/widgets/kasir_search_bar.dart';
import 'package:warunika/pages/kasir/widgets/product_card.dart';
import 'package:warunika/pages/kasir/widgets/product_option_sheet.dart';
import 'package:warunika/pages/kasir/widgets/scanner_page.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<Product> _products = List.generate(20, _dummyProduct);
  final List<CartItem> _cart = [];

  String _query = '';
  String _category = 'Semua';
  bool _isGrid = true;
  bool _isLoading = false;

  // Data contoh, ganti dengan data dari repository.
  static Product _dummyProduct(int i) {
    const menu = [
      ('Kopi Susu Gula Aren', 'Kopi', 22000),
      ('Americano Iced', 'Kopi', 18000),
      ('Matcha Latte', 'Non-Kopi', 24000),
      ('Croissant Butter', 'Makanan', 20000),
    ];
    final (name, category, price) = menu[i % menu.length];
    return Product(
      id: 'p$i',
      name: i < menu.length ? name : '$name ${i ~/ menu.length + 1}',
      description: 'Deskripsi singkat $name',
      category: category,
      price: price,
      stock: 24,
      barcode: '${8990000000000 + i}',
    );
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openCart() {
    showCartSheet(
      context,
      cart: _cart,
      onChanged: () => setState(() {}),
      onAddVariant: _openOptions,
      onPay: (_) => _openPayment(),
    );
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent * 0.85 && !_isLoading) {
      _loadMore();
    }
  }

  Future<void> _openPayment() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentScreen(cart: _cart)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _loadMore() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    setState(() {
      final start = _products.length;
      _products.addAll(List.generate(15, (i) => _dummyProduct(start + i)));
      _isLoading = false;
    });
  }

  int _qtyOf(Product product) => _cart
      .where((item) => item.product.id == product.id)
      .fold(0, (sum, item) => sum + item.qty);

  Future<void> _openOptions(Product product) async {
    final CartItem? result = await showProductOptionSheet(
      context,
      product: product,
      maxQty: product.stock - _qtyOf(product),
    );
    if (result == null || !mounted) return;

    setState(() {
      final index = _cart.indexWhere(result.sameAs);
      if (index == -1) {
        _cart.add(result);
      } else {
        _cart[index].qty += result.qty;
      }
    });
  }

  Future<void> _scan() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ScannerPage()),
    );

    if (code == null || !mounted) return;

    final index = _products.indexWhere((p) => p.barcode == code);
    if (index == -1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Produk $code tidak ditemukan')));
      return;
    }

    await _openOptions(_products[index]);
  }

  // +/- pada kartu mengubah varian yang terakhir ditambahkan.
  void _changeQty(Product product, int delta) {
    setState(() {
      final item = _cart.lastWhere((item) => item.product.id == product.id);
      item.qty += delta;
      if (item.qty == 0) _cart.remove(item);
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _products.where((p) {
      return (_category == 'Semua' || p.category == _category) &&
          p.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    final counts = <String, int>{'Semua': _products.length};
    for (final p in _products) {
      counts[p.category] = (counts[p.category] ?? 0) + 1;
    }

    final itemCount = _cart.fold(0, (sum, item) => sum + item.qty);
    final total = _cart.fold(0, (sum, item) => sum + item.total);

    return Scaffold(
      appBar: GlobalAppBar(
        onProfilePressed: () {
          // Buka halaman profil
        },
      ),
      body: Column(
        children: [
          KasirSearchBar(
            cartCount: itemCount,
            onChanged: (value) => setState(() => _query = value),
            onScan: _scan,
            onCart: () {
              _openCart();
            },
          ),
          CategoryTabs(
            counts: counts,
            selected: _category,
            onSelected: (value) => setState(() => _category = value),
            isGrid: _isGrid,
            onToggleView: () => setState(() => _isGrid = !_isGrid),
          ),
          Expanded(
            child: Scrollbar(
              controller: _scrollController,
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid.builder(
                      itemCount: visible.length,
                      gridDelegate: _isGrid
                          ? const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 220,
                              mainAxisExtent: 280,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            )
                          : const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 1,
                              mainAxisExtent: 128,
                              mainAxisSpacing: 10,
                            ),
                      itemBuilder: (context, index) {
                        final product = visible[index];
                        return ProductCard(
                          product: product,
                          qty: _qtyOf(product),
                          isGrid: _isGrid,
                          onOptions: () => _openOptions(product),
                          onPlus: () => _changeQty(product, 1),
                          onMinus: () => _changeQty(product, -1),
                        );
                      },
                    ),
                  ),
                  if (_isLoading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _cart.isEmpty
          ? null
          : CartBar(
              itemCount: itemCount,
              total: total,
              onDetail: () {
                _openCart();
              },
              onCheckout: () {
                _openPayment();
              },
            ),
    );
  }
}
