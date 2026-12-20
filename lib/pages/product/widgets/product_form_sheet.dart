import 'dart:async';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/id.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/models/category.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/product_option.dart';
import 'package:warunika/pages/kasir/widgets/scanner_page.dart';
import 'package:warunika/core/utils/image_storage.dart';
import 'package:warunika/pages/product/widgets/option_editor.dart';
import 'package:warunika/pages/product/widgets/product_image.dart';
import 'package:warunika/components/thousands_formatter.dart';

class ProductFormResult {
  const ProductFormResult({required this.product, required this.options});

  final Product product;
  final List<OptionGroup> options;
}

Future<ProductFormResult?> showProductFormSheet(
  BuildContext context, {
  Product? initial,
  List<OptionGroup> initialOptions = const [],
  required List<Category> categories,
  required bool Function(String barcode) isBarcodeTaken,
  Future<bool> Function()? onDelete,
}) {
  return showModalBottomSheet<ProductFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _ProductForm(
      initial: initial,
      initialOptions: initialOptions,
      categories: categories,
      isBarcodeTaken: isBarcodeTaken,
      onDelete: onDelete,
    ),
  );
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({
    this.initial,
    required this.categories,
    required this.isBarcodeTaken,
    this.onDelete,
    this.initialOptions = const [],
  });

  final Product? initial;
  final List<Category> categories;
  final bool Function(String barcode) isBarcodeTaken;
  final Future<bool> Function()? onDelete;
  final List<OptionGroup> initialOptions;

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _price = TextEditingController(
    text: formatThousandsOrEmpty(widget.initial?.price),
  );
  late final _stock = TextEditingController(
    text: formatThousandsOrEmpty(widget.initial?.stock),
  );
  late final _barcode = TextEditingController(text: widget.initial?.barcode);
  late final _description = TextEditingController(
    text: widget.initial?.description,
  );
  final _picker = ImagePicker();
  late String? _imageName = widget.initial?.imageUrl;
  late bool _active = widget.initial?.isActive ?? true;
  late final _cost = TextEditingController(
    text: formatThousandsOrEmpty(widget.initial?.cost),
  );

  final List<String> _created = [];
  bool _submitted = false;

  late String? _categoryId = widget.initial?.categoryId;

  late List<OptionGroup> _groups = List.of(widget.initialOptions);

  Map<String, String> _errors = {};

  @override
  void dispose() {
    if (!_submitted) {
      for (final name in _created) {
        unawaited(ImageStorage.instance.delete(name));
      }
    }

    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _barcode.dispose();
    _description.dispose();
    _cost.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final price = parseThousands(_price.text);
    final stock = parseThousands(_stock.text);
    final barcode = _barcode.text.trim();
    final costText = _cost.text.trim();
    final cost = costText.isEmpty ? null : parseThousands(costText);

    final errors = <String, String>{};
    if (name.isEmpty) errors['name'] = 'Nama produk wajib diisi';
    if (_categoryId == null) errors['category'] = 'Pilih salah satu kategori';
    if (price == null) errors['price'] = 'Harga wajib diisi';
    if (stock == null) errors['stock'] = 'Stok wajib diisi';
    if (barcode.isNotEmpty && widget.isBarcodeTaken(barcode)) {
      errors['barcode'] = 'Barcode sudah dipakai produk lain';
    }
    if (costText.isNotEmpty && cost == null) {
      errors['cost'] = 'Harga modal tidak valid';
    }

    final seen = <String>{};
    for (final g in _groups) {
      final problem =
          g.validate() ??
          (seen.add(g.name.trim().toLowerCase())
              ? null
              : 'Nama grup "${g.name}" kembar');
      if (problem != null) {
        errors['options'] = problem;
        break;
      }
    }

    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }

    final category = widget.categories.firstWhere((e) => e.id == _categoryId);

    _submitted = true;

    for (final name in _created) {
      if (name != _imageName) {
        unawaited(ImageStorage.instance.delete(name));
      }
    }

    Navigator.pop(
      context,
      ProductFormResult(
        product: Product(
          id: widget.initial?.id ?? generateId(),
          name: name,
          categoryId: category.id,
          category: category.name,
          price: price!,
          stock: stock!,
          description: _description.text.trim(),
          barcode: barcode.isEmpty ? null : barcode,
          imageUrl: _imageName,
          isActive: _active,
          cost: cost,
        ),
        options: _groups,
      ),
    );
  }

  Future<void> _scan() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ScannerPage()),
    );
    if (code != null) setState(() => _barcode.text = code);
  }

  Future<void> _delete() async {
    final deleted = await widget.onDelete!();
    if (deleted && mounted) Navigator.pop(context);
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxHeight: 1024,
        maxWidth: 1024,
        imageQuality: 80,
      );
      if (picked == null) return;
      final name = await ImageStorage.instance.save(picked);

      if (!mounted) {
        unawaited(ImageStorage.instance.delete(name));
        return;
      }
      setState(() {
        _created.add(name);
        _imageName = name;
        _errors = {..._errors}..remove('image');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _errors = {..._errors, 'image': 'Gagal mengambil gambar'});
    }
  }

  Future<void> _chooseImage() async {
    final action = await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(LucideIcons.camera),
              title: Text('Ambil dari kamera'),
              onTap: () => Navigator.pop(sheetContext, 'camera'),
            ),
            ListTile(
              leading: Icon(LucideIcons.image),
              title: Text('Ambil dari galeri'),
              onTap: () => Navigator.pop(sheetContext, 'gallery'),
            ),
            if (_imageName != null)
              ListTile(
                leading: const Icon(LucideIcons.trash2),
                title: const Text('Hapus foto'),
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
          ],
        ),
      ),
    );
    switch (action) {
      case 'camera':
        await _pick(ImageSource.camera);
      case 'gallery':
        await _pick(ImageSource.gallery);
      case 'remove':
        setState(() => _imageName = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final isEdit = widget.initial != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEdit ? 'Edit Produk' : 'Tambah Produk',
              style: AppTypography.getText(
                size: 18,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.sm,
            _imagePicker(),
            AppSpacing.md,
            _field(
              'Nama Produk',
              'name',
              _name,
              placeholder: 'Contoh: Ice Cappucino',
            ),
            _categoryPicker(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  flex: 3,
                  child: _field(
                    'Harga',
                    'price',
                    _price,
                    placeholder: '0',
                    digitsOnly: true,
                    maxLength: 9,
                    prefix: 'Rp',
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: _field(
                    'Stok',
                    'stock',
                    _stock,
                    placeholder: '0',
                    digitsOnly: true,
                    maxLength: 6,
                  ),
                ),
              ],
            ),
            _field(
              'Harga modal (opsional)',
              'cost',
              _cost,
              placeholder: 'Kosongkan kalau belum tahu',
              digitsOnly: true,
              maxLength: 9,
              prefix: 'Rp',
            ),
            _marginHint(),
            _field(
              'Barcode (opsional)',
              'barcode',
              _barcode,
              placeholder: 'Ketik atau scan',
              trailing: IconButton(
                tooltip: 'Scan barcode',
                icon: const Icon(LucideIcons.qrCode, size: 18),
                onPressed: _scan,
              ),
            ),
            _field(
              'Deskripsi (opsional)',
              'description',
              _description,
              placeholder: 'Keterangan singkat',
            ),
            AppSpacing.sm,
            OptionEditor(
              groups: _groups,
              error: _errors['options'],
              onChanged: (value) => setState(() {
                _groups = value;
                _errors = {..._errors}..remove('options');
              }),
            ),
            AppSpacing.sm,
            ShadSwitch(
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              label: Text('Produk aktif'),
              sublabel: Text('Produk nonaktif tidak tampil di kasir'),
            ),
            AppSpacing.md,
            ShadButton(
              height: 48,
              onPressed: _submit,
              child: Text(isEdit ? "Simpan Perubahan" : "Simpan Produk"),
            ),
            if (isEdit && widget.onDelete != null) ...[
              AppSpacing.sm,
              ShadButton.ghost(
                height: 48,
                foregroundColor: colors.destructive,
                leading: Icon(LucideIcons.trash2, size: 18),
                onPressed: _delete,
                child: Text('Hapus Produk'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTypography.getText(
          size: 13,
          weight: AppTypography.semibold,
          color: ShadTheme.of(context).colorScheme.foreground,
        ),
      ),
    );
  }

  Widget _field(
    String label,
    String key,
    TextEditingController controller, {
    required String placeholder,
    bool digitsOnly = false,
    int? maxLength,
    String? prefix,
    Widget? trailing,
  }) {
    final colors = ShadTheme.of(context).colorScheme;
    final error = _errors[key];

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label(label),
          ShadInput(
            controller: controller,
            placeholder: Text(placeholder),
            keyboardType: digitsOnly ? TextInputType.number : null,
            inputFormatters: [
              if (digitsOnly) ThousandsFormatter(maxDigits: maxLength ?? 9),
              if (!digitsOnly && maxLength != null)
                LengthLimitingTextInputFormatter(maxLength),
            ],
            leading: prefix == null ? null : Text(prefix),
            trailing: trailing,
            onChanged: (_) => setState(() {
              if (error != null) _errors = {..._errors}..remove(key);
            }),
          ),
          if (error != null) ...[
            AppSpacing.xs,
            Text(
              error,
              style: AppTypography.getText(size: 12, color: colors.destructive),
            ),
          ],
        ],
      ),
    );
  }

  Widget _categoryPicker() {
    final colors = ShadTheme.of(context).colorScheme;
    final error = _errors['category'];

    return Padding(
      padding: EdgeInsetsGeometry.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('Kategori'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in widget.categories)
                ChoiceChip(
                  label: Text(category.name),
                  avatar: Icon(category.icon, size: 16),
                  selected: category.id == _categoryId,
                  showCheckmark: false,
                  selectedColor: colors.primary.withValues(alpha: 0.12),
                  side: BorderSide(
                    color: category.id == _categoryId
                        ? colors.primary
                        : colors.border,
                  ),
                  onSelected: (_) => setState(() {
                    _categoryId = category.id;
                    _errors = {..._errors}..remove('category');
                  }),
                ),
            ],
          ),
          if (error != null) ...[
            AppSpacing.xs,
            Text(
              error,
              style: AppTypography.getText(size: 12, color: colors.destructive),
            ),
          ],
        ],
      ),
    );
  }

  Widget _imagePicker() {
    final colors = ShadTheme.of(context).colorScheme;
    final error = _errors['image'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Foto Produk (opsional)'),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _chooseImage,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox.square(
                    dimension: 96,
                    child: ProductImage(fileName: _imageName),
                  ),
                ),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: colors.primary,
                    child: Icon(
                      LucideIcons.camera,
                      size: 14,
                      color: colors.primaryForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (error != null) ...[
            AppSpacing.xs,
            Text(
              error,
              style: AppTypography.getText(size: 12, color: colors.destructive),
            ),
          ],
        ],
      ),
    );
  }

  Widget _marginHint() {
    final price = parseThousands(_price.text);
    final cost = parseThousands(_cost.text);
    if (price == null || price <= 0 || cost == null) {
      return const SizedBox.shrink();
    }

    final colors = ShadTheme.of(context).colorScheme;
    final profit = price - cost;
    final margin = (profit * 100 / price).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        profit < 0
            ? 'Rugi ${rupiah(-profit)} per item'
            : 'Laba ${rupiah(profit)} per item • margin $margin%',
        style: AppTypography.getText(
          size: 12,
          color: profit < 0 ? colors.destructive : colors.mutedForeground,
        ),
      ),
    );
  }
}
