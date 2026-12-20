import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/category_repository.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/option_repository.dart';
import 'package:warunika/core/database/product_repository.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/category.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/product/widgets/category_card.dart';
import 'package:warunika/pages/product/widgets/category_form_sheet.dart';
import 'package:warunika/pages/product/widgets/product_form_sheet.dart';
import 'package:warunika/pages/product/widgets/product_tile.dart';
import 'package:warunika/core/utils/image_storage.dart';

import 'dart:async';

class ProductManageScreen extends StatefulWidget {
  const ProductManageScreen({super.key});

  @override
  State<ProductManageScreen> createState() => _ProductManageScreenState();
}

class _ProductManageScreenState extends State<ProductManageScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );

  final _categoryRepo = CategoryRepository();
  final _productRepo = ProductRepository();
  final _optionRepo = OptionRepository();
  final _searchController = TextEditingController();
  final _settingsRepo = SettingsRepository();
  String _storeName = '';
  Timer? _debounce;
  int _loadSeq = 0;

  String _query = '';
  String? _filterCategoryId;
  int _totalProducts = 0;

  List<Category> _categories = [];
  List<Product> _products = [];
  bool _loading = true;
  bool _isBarcodeTaken(String barcode, {String? exceptId}) =>
      _products.any((p) => p.id != exceptId && p.barcode == barcode);

  @override
  void initState() {
    super.initState();
    _load();
    _loadStoreName();
    DataEvents.settings.addListener(_loadStoreName); // tambahkan
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;

    try {
      final categories = await _categoryRepo.getAll();

      if (_filterCategoryId != null &&
          !categories.any((c) => c.id == _filterCategoryId)) {
        _filterCategoryId = null;
      }

      final products = await _productRepo.search(
        query: _query,
        categoryId: _filterCategoryId,
      );
      final total = await _productRepo.count();

      if (!mounted || seq != _loadSeq) return;

      setState(() {
        _categories = categories;
        _products = products;
        _totalProducts = total;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      setState(() => _loading = false);
      _showError('Gagal memuat data');
    }
  }

  Future<void> _loadStoreName() async {
    try {
      final p = await _settingsRepo.getStoreProfile();
      if (mounted) setState(() => _storeName = p.name);
    } catch (_) {}
  }

  void _showError(String message) {
    ShadToaster.of(context).show(
      ShadToast.destructive(
        title: const Text('Terjadi kesalahan'),
        description: Text(message),
      ),
    );
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: 300), () {
      _query = value;
      _load();
    });
  }

  Future<void> _addCategory() async {
    final result = await showCategoryFormSheet(
      context,
      isDuplicate: (name) =>
          _categories.any((e) => e.name.toLowerCase() == name.toLowerCase()),
    );
    if (result == null || !mounted) return;

    try {
      await _categoryRepo.insert(result);
    } on DuplicateNameException {
      _showError('Kategori ${result.name} sudah ada');
      return;
    }

    await _load();
    if (!mounted) return;

    ShadToaster.of(context).show(
      ShadToast(
        title: const Text('Berhasil'),
        description: Text('Kategori ${result.name} ditambahkan'),
      ),
    );
  }

  Future<void> _editCategory(Category category) async {
    final result = await showCategoryFormSheet(
      context,
      initial: category,
      isDuplicate: (name) => _categories.any(
        (c) =>
            c.id != category.id && c.name.toLowerCase() == name.toLowerCase(),
      ),
      onDelete: () => _deleteCategory(category),
    );
    if (result == null || !mounted) return;

    if (category.isActive && !result.isActive && category.productCount > 0) {
      final ok = await showShadDialog<bool>(
        context: context,
        builder: (dialogContext) => ShadDialog.alert(
          title: Text('Nonaktifkan kategori?'),
          description: Text(
            '${category.productCount} produk di ${category.name} '
            'tidak akan tampil di kasir.',
          ),
          actions: [
            ShadButton.outline(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ShadButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Nonaktifkan'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    try {
      await _categoryRepo.update(result);
    } on DuplicateNameException {
      _showError('Kategori ${result.name} sudah ada');
      return;
    }

    await _load();
    debugPrint(
      'DB: ${_categories.firstWhere((c) => c.id == result.id).isActive}',
    );
    if (!mounted) return;

    final statusChanged = category.isActive != result.isActive;
    final text = statusChanged
        ? 'Kategori ${result.name} ${result.isActive ? 'diaktifkan' : 'dinonaktifkan'}'
        : 'Kategori ${result.name} diperbarui';

    ShadToaster.of(
      context,
    ).show(ShadToast(title: const Text('Berhasil'), description: Text(text)));
  }

  Future<bool> _deleteCategory(Category category) async {
    if (category.productCount > 0) {
      _showError(
        '${category.name} masih punya ${category.productCount} produk',
      );
      return false;
    }

    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: const Text('Hapus kategori?'),
        description: Text('${category.name} akan dihapus permanen.'),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;

    try {
      await _categoryRepo.delete(category.id);
    } on CategoryInUseException {
      _showError('${category.name} masih dipakai produk');
      return false;
    }

    await _load();
    if (!mounted) return true;

    ShadToaster.of(context).show(
      ShadToast(
        title: const Text('Berhasil'),
        description: Text('${category.name} berhasil dihapus'),
      ),
    );
    return true;
  }

  Future<void> _addProduct() async {
    final active = _categories.where((c) => c.isActive).toList();

    if (active.isEmpty) {
      _showError('Belum ada kategori aktif. Buat atau aktifkan dulu');
      _tabController.animateTo(1);
      return;
    }

    final result = await showProductFormSheet(
      context,
      categories: active,
      isBarcodeTaken: _isBarcodeTaken,
    );
    if (result == null || !mounted) return;

    final product = result.product;

    try {
      await _productRepo.insert(product);
      if (result.options.isNotEmpty) {
        await _optionRepo.replaceForProduct(product.id, result.options);
      }
    } on DuplicateBarcodeException {
      await ImageStorage.instance.delete(product.imageUrl);
      _showError('Barcode sudah dipakai produk lain');
      return;
    }

    await _load();
    if (!mounted) return;

    ShadToaster.of(context).show(
      ShadToast(
        title: const Text('Berhasil'),
        description: Text('${product.name} ditambahkan'),
      ),
    );
  }

  Future<void> _editProduct(Product product) async {
    final options = await _optionRepo.getByProduct(product.id);
    if (!mounted) return;

    final result = await showProductFormSheet(
      context,
      initial: product,
      initialOptions: options,
      categories: _categories
          .where((c) => c.isActive || c.id == product.categoryId)
          .toList(),
      isBarcodeTaken: (barcode) =>
          _isBarcodeTaken(barcode, exceptId: product.id),
      onDelete: () => _deleteProduct(product),
    );
    if (result == null || !mounted) return;

    final updated = result.product;

    try {
      await _productRepo.update(updated);
      await _optionRepo.replaceForProduct(updated.id, result.options);
    } on DuplicateBarcodeException {
      if (updated.imageUrl != product.imageUrl) {
        await ImageStorage.instance.delete(updated.imageUrl);
      }
      _showError('Barcode sudah dipakai produk lain');
      return;
    }

    if (product.imageUrl != updated.imageUrl) {
      await ImageStorage.instance.delete(product.imageUrl);
    }

    await _load();
    if (!mounted) return;

    ShadToaster.of(context).show(
      ShadToast(
        title: const Text('Berhasil'),
        description: Text('${updated.name} diperbarui'),
      ),
    );
  }

  Future<bool> _deleteProduct(Product product) async {
    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: const Text('Hapus produk?'),
        description: Text('${product.name} akan dihapus permanen.'),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;

    await _productRepo.delete(product.id);
    await ImageStorage.instance.delete(product.imageUrl);

    await _load();
    if (!mounted) return true;

    ShadToaster.of(context).show(
      ShadToast(
        title: const Text('Berhasil'),
        description: Text('${product.name} berhasil dihapus'),
      ),
    );
    return true;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _debounce?.cancel();
    _searchController.dispose();
    DataEvents.settings.removeListener(_loadStoreName);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Kelola Produk & Kategori",
              style: AppTypography.getText(
                size: 17,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            if (_storeName.isNotEmpty)
              Text(
                _storeName,
                style: AppTypography.getText(
                  size: 13,
                  color: colors.mutedForeground,
                ),
              ),
          ],
        ),
        actions: [
          ShadButton(
            size: ShadButtonSize.sm,
            leading: Icon(LucideIcons.plus, size: 16),
            onPressed: _onAdd,
            child: Text('Tambah'),
          ),
          AppSpacing.mdH,
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: colors.primary,
          unselectedLabelColor: colors.mutedForeground,
          indicatorColor: colors.primary,
          indicatorSize: TabBarIndicatorSize.tab, // garis selebar tab
          dividerColor: colors.border,
          labelStyle: AppTypography.getText(
            size: 14,
            weight: AppTypography.semibold,
          ),
          tabs: [
            Tab(text: 'Produk ($_totalProducts)'),
            Tab(text: 'Kategori (${_categories.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [_productTab(), _categoryTab()],
            ),
    );
  }

  void _onAdd() {
    _tabController.index == 1 ? _addCategory() : _addProduct();
  }

  Widget _categoryTab() {
    final colors = ShadTheme.of(context).colorScheme;

    if (_categories.isEmpty) {
      return Center(
        child: Text(
          'Belum ada kategori.\nTekan Tambah untuk membuat.',
          textAlign: TextAlign.center,
          style: AppTypography.getText(size: 14, color: colors.mutedForeground),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final category = _categories[index];
        return CategoryCard(
          category: category,
          onEdit: () => _editCategory(category),
        );
      },
      separatorBuilder: (_, _) => AppSpacing.sm,
      itemCount: _categories.length,
    );
  }

  Widget _productTab() {
    return Column(
      children: [
        _productFilters(),
        Expanded(child: _productList()),
      ],
    );
  }

  Widget _productList() {
    final colors = ShadTheme.of(context).colorScheme;

    if (_products.isEmpty) {
      final message = _totalProducts == 0
          ? 'Belum ada produk.\nTekan Tambah untuk membuat.'
          : 'Tidak ada produk yang cocok.';

      return Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: AppTypography.getText(color: colors.mutedForeground, size: 14),
        ),
      );
    }

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(16),
      itemCount: _products.length,
      separatorBuilder: (_, _) => AppSpacing.sm,
      itemBuilder: (context, index) => ProductTile(
        product: _products[index],
        onEdit: () => _editProduct(_products[index]),
      ),
    );
  }

  Widget _productFilters() {
    final colors = ShadTheme.of(context).colorScheme;
    final options = <(String, String?)>[
      ('Semua', null),
      for (final c in _categories) (c.name, c.id),
    ];

    return Padding(
      padding: EdgeInsetsGeometry.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          ShadInput(
            controller: _searchController,
            placeholder: Text('Cari nama atau barcode'),
            leading: Icon(LucideIcons.search, size: 18),
            onChanged: _onSearchChanged,
          ),
          AppSpacing.sm,
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              separatorBuilder: (_, _) => AppSpacing.smH,
              itemCount: options.length,
              itemBuilder: (context, index) {
                final (label, id) = options[index];
                final selected = id == _filterCategoryId;

                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: colors.primary,
                  backgroundColor: colors.card,
                  side: BorderSide(
                    color: selected ? colors.primary : colors.border,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? colors.primaryForeground
                        : colors.foreground,
                  ),
                  onSelected: (_) {
                    setState(() => _filterCategoryId = id);
                    _load();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
