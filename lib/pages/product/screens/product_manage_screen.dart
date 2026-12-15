import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/category.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/product/widgets/category_card.dart';
import 'package:warunika/pages/product/widgets/category_form_sheet.dart';
import 'package:warunika/pages/product/widgets/product_tile.dart';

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

  final List<Category> _categories = [
    const Category(
      id: 1,
      name: 'Kopi',
      icon: LucideIcons.coffee,
      tone: CategoryTone.primary,
      productCount: 2,
    ),
    const Category(
      id: 2,
      name: 'Non-Kopi',
      icon: LucideIcons.cupSoda,
      tone: CategoryTone.secondary,
      productCount: 1,
    ),
    const Category(
      id: 3,
      name: 'Makanan',
      icon: LucideIcons.utensils,
      tone: CategoryTone.tertiary,
      productCount: 1,
    ),
    const Category(
      id: 4,
      name: 'Snack',
      icon: LucideIcons.croissant,
      tone: CategoryTone.primary,
      productCount: 2,
    ),
  ];

  final List<Product> _products = [
    const Product(
      id: 1,
      name: 'Kopi Susu Gula Aren',
      description: '',
      category: 'Kopi',
      price: 22000,
      stock: 24,
    ),
    const Product(
      id: 2,
      name: 'Americano Iced',
      description: '',
      category: 'Kopi',
      price: 18000,
      stock: 32,
    ),
    const Product(
      id: 3,
      name: 'Matcha Latte',
      description: '',
      category: 'Non-Kopi',
      price: 24000,
      stock: 4,
    ),
    const Product(
      id: 4,
      name: 'Nasi Goreng Spesial',
      description: '',
      category: 'Makanan',
      price: 28000,
      stock: 12,
    ),
    const Product(
      id: 5,
      name: 'Croissant Butter',
      description: '',
      category: 'Snack',
      price: 20000,
      stock: 8,
    ),
    const Product(
      id: 6,
      name: 'Kentang Goreng',
      description: '',
      category: 'Snack',
      price: 15000,
      stock: 2,
    ),
  ];

  Future<void> _addCategory() async {
    final result = await showCategoryFormSheet(
      context,
      isDuplicate: (name) =>
          _categories.any((e) => e.name.toLowerCase() == name.toLowerCase()),
    );
    if (result == null || !mounted) return;

    final exists = _categories.any(
      (e) => e.name.toLowerCase() == result.name.toLowerCase(),
    );

    if (exists) {
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: Text('Gagal menambah data'),
          description: Text('Kategori ${result.name} sudah ada'),
        ),
      );
    }

    setState(() {
      _categories.add(result);
    });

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

    setState(() {
      final index = _categories.indexWhere((e) => e.id == category.id);
      _categories[index] = result;
    });

    ShadToaster.of(context).show(
      ShadToast(
        title: const Text('Berhasil'),
        description: Text('Kategori ${result.name} diperbarui'),
      ),
    );
  }

  Future<bool> _deleteCategory(Category category) async {
    if (category.productCount > 0) {
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Tidak bisa dihapus'),
          description: Text(
            '${category.name} masih punya ${category.productCount} produk',
          ),
        ),
      );
      return false;
    }

    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: Text('Hapus Kategori'),
        description: Text('${category.name} akan dihapus permanen'),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text("Batal"),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;

    setState(() => _categories.removeWhere((e) => e.id == category.id));

    ShadToaster.of(context).show(
      ShadToast(
        title: Text('Berhasil'),
        description: Text('${category.name} berhasil dihapus'),
      ),
    );
    return true;
  }

  @override
  void dispose() {
    _tabController.dispose();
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
            Text(
              'Kopi Senja',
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
            Tab(text: 'Produk (${_products.length})'),
            Tab(text: 'Kategori (${_categories.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_productTab(), _categoryTab()],
      ),
    );
  }

  void _onAdd() {
    if (_tabController.index == 1) {
      _addCategory();
      return;
    }

    ShadToaster.of(context).show(
      const ShadToast(
        title: Text('Tambah Produk'),
        description: Text('Form segera dibuat'),
      ),
    );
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
    final colors = ShadTheme.of(context).colorScheme;

    if (_products.isEmpty) {
      return Center(
        child: Text(
          'Belum ada produk.\nTekan Tambah untuk membuat.',
          textAlign: TextAlign.center,
          style: AppTypography.getText(size: 14, color: colors.mutedForeground),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(16),
      itemCount: _products.length,
      separatorBuilder: (_, _) => AppSpacing.sm,
      itemBuilder: (context, index) =>
          ProductTile(product: _products[index], onEdit: () {}),
    );
  }
}
