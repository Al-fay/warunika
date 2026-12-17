import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/category_repository.dart';
import 'package:warunika/core/database/product_repository.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/widgets/global_app_bar.dart';
import 'package:warunika/models/category.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/kasir/screens/payment_screen.dart';
import 'package:warunika/pages/kasir/widgets/cart_sheet.dart';
import 'package:warunika/pages/kasir/widgets/category_tabs.dart';
import 'package:warunika/pages/kasir/widgets/cart_bar.dart';
import 'package:warunika/pages/kasir/widgets/kasir_search_bar.dart';
import 'package:warunika/pages/kasir/widgets/product_card.dart';
import 'package:warunika/pages/kasir/widgets/product_option_sheet.dart';
import 'package:warunika/pages/kasir/widgets/scanner_page.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/option_repository.dart';

import 'dart:async';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<CartItem> _cart = [];
  final _optionRepo = OptionRepository();

  String _query = '';
  String _category = 'Semua';
  bool _isGrid = true;

  final _categoryRepo = CategoryRepository();
  final _productRepo = ProductRepository();
  Timer? _debounce;
  int _loadSeq = 0;

  List<Product> _products = [];
  List<Category> _categories = [];
  bool _loading = true;
  void _onCatalogChanged() => _load();

  @override
  void initState() {
    super.initState();
    _load();
    DataEvents.catalog.addListener(_onCatalogChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    DataEvents.catalog.removeListener(_onCatalogChanged);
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

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: 300), () {
      _query = value;
      _load();
    });
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;

    try {
      final categories = await _categoryRepo.getAll(onlyActive: true);

      if (_category != 'Semua' && !categories.any((e) => e.name == _category)) {
        _category = 'Semua';
      }

      final categoryId = categories
          .where((e) => e.name == _category)
          .firstOrNull
          ?.id;

      final products = await _productRepo.search(
        query: _query,
        categoryId: categoryId,
        onlyActive: true,
      );

      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _categories = categories;
        _products = products;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      setState(() => _loading = false);
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Gagal memuat produk'),
          description: const Text('Tarik layar ke bawah untuk mencoba lagi'),
        ),
      );
    }
  }

  Future<void> _openPayment() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentScreen(cart: _cart)),
    );
    if (mounted) setState(() {});
  }

  int _qtyOf(Product product) => _cart
      .where((item) => item.product.id == product.id)
      .fold(0, (sum, item) => sum + item.qty);

  Future<void> _openOptions(Product product) async {
    final groups = await _optionRepo.getByProduct(product.id);
    if (!mounted) return;

    final CartItem? result = await showProductOptionSheet(
      context,
      product: product,
      groups: groups,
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

    final product = await _productRepo.getByBarcode(code, onlyActive: true);
    if (!mounted) return;

    if (product == null) {
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Produk tidak ditemukan'),
          description: Text('Barcode $code belum terdaftar'),
        ),
      );
      return;
    }

    if (product.stock - _qtyOf(product) <= 0) {
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Stok habis'),
          description: Text('${product.name} tidak bisa ditambahkan'),
        ),
      );
      return;
    }

    await _openOptions(product);
  }

  void _changeQty(Product product, int delta) {
    setState(() {
      final item = _cart.lastWhere((item) => item.product.id == product.id);
      item.qty += delta;
      if (item.qty == 0) _cart.remove(item);
    });
  }

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{
      'Semua': _categories.fold(0, (sum, c) => sum + c.productCount),
      for (final c in _categories) c.name: c.productCount,
    };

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
            onChanged: _onSearchChanged,
            onScan: _scan,
            onCart: () {
              _openCart();
            },
          ),
          CategoryTabs(
            counts: counts,
            selected: _category,
            onSelected: (value) {
              setState(() => _category = value);
              _load();
            },
            isGrid: _isGrid,
            onToggleView: () => setState(() => _isGrid = !_isGrid),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _products.isEmpty
                ? _emptyState(counts['Semua'] == 0)
                : RefreshIndicator(
                    onRefresh: _load,
                    child: Scrollbar(
                      controller: _scrollController,
                      child: CustomScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.all(12),
                            sliver: SliverGrid.builder(
                              itemCount: _products.length,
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
                                final product = _products[index];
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
                        ],
                      ),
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

  Widget _emptyState(bool noProductsAtAll) {
    final colors = ShadTheme.of(context).colorScheme;

    return Center(
      child: Text(
        noProductsAtAll
            ? 'Belum ada produk.\nTambahkan di Pengaturan > Kelola Produk.'
            : 'Tidak ada produk yang cocok',
        textAlign: TextAlign.center,
        style: AppTypography.getText(size: 14, color: colors.mutedForeground),
      ),
    );
  }
}
