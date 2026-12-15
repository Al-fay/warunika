import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/category.dart';
import 'package:warunika/pages/product/widgets/category_card.dart';
import 'package:warunika/pages/product/widgets/category_form_sheet.dart';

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

    final nextId =
        _categories.fold<int>(0, (max, c) => c.id > max ? c.id : max) + 1;

    setState(() {
      _categories.add(
        Category(
          id: nextId,
          name: result.name,
          icon: result.icon,
          tone: result.tone,
        ),
      );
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
            Tab(text: 'Produk (6)'),
            Tab(text: 'Kategori (${_categories.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          Center(child: Text('Daftar produk')),
          _categoryTab(),
        ],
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
}
