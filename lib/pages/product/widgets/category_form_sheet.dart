import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_colors.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/id.dart';
import 'package:warunika/models/category.dart';

Future<Category?> showCategoryFormSheet(
  BuildContext context, {
  Category? initial,
  required bool Function(String name) isDuplicate,
  Future<bool> Function()? onDelete,
}) {
  return showModalBottomSheet<Category>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _CategoryForm(
      initial: initial,
      isDuplicate: isDuplicate,
      onDelete: onDelete,
    ),
  );
}

const _icons = <IconData>[
  LucideIcons.package,
  LucideIcons.tag,
  LucideIcons.store,
  LucideIcons.shoppingBasket,
  LucideIcons.gift,
  LucideIcons.coffee,
  LucideIcons.cupSoda,
  LucideIcons.utensils,
  LucideIcons.croissant,
  LucideIcons.cake,
  LucideIcons.wrench,
  LucideIcons.car,
  LucideIcons.bike,
  LucideIcons.fuel,
  LucideIcons.cog,
  LucideIcons.hammer,
  LucideIcons.scissors,
  LucideIcons.zap,
  LucideIcons.droplets,
  LucideIcons.printer,
  LucideIcons.key,
  LucideIcons.shirt,
  LucideIcons.smartphone,
  LucideIcons.laptop,
  LucideIcons.camera,
  LucideIcons.pill,
  LucideIcons.stethoscope,
  LucideIcons.bookOpen,
  LucideIcons.graduationCap,
  LucideIcons.dumbbell,
  LucideIcons.truck,
];

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({this.initial, required this.isDuplicate, this.onDelete});

  final Category? initial;
  final bool Function(String name) isDuplicate;
  final Future<bool> Function()? onDelete;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _nameController = TextEditingController(
    text: widget.initial?.name,
  );
  late IconData _icon = widget.initial?.icon ?? _icons.first;
  late CategoryTone _tone = widget.initial?.tone ?? CategoryTone.primary;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      setState(() => _error = 'Nama kategori wajib diisi');
      return;
    }

    if (widget.isDuplicate(name)) {
      setState(() => _error = 'Kategori "$name" sudah ada');
      return;
    }

    Navigator.pop(
      context,
      Category(
      id: widget.initial?.id ?? newId(),
        name: name,
        icon: _icon,
        tone: _tone,
        productCount: widget.initial?.productCount ?? 0,
      ),
    );
  }

  Future<void> _delete() async {
    final deleted = await widget.onDelete!();
    if (deleted && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final isEdit = widget.initial != null;

    return SingleChildScrollView(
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
            isEdit ? 'Edit Kategori' : 'Tambah Kategori',
            style: AppTypography.getText(
              size: 18,
              weight: AppTypography.bold,
              color: colors.foreground,
            ),
          ),
          AppSpacing.md,
          _label('Nama Kategori'),
          ShadInput(
            controller: _nameController,
            placeholder: Text("Contoh: Minuman Dingin"),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          if (_error != null) ...[
            AppSpacing.xs,
            Text(
              _error!,
              style: AppTypography.getText(size: 12, color: colors.destructive),
            ),
          ],
          AppSpacing.md,
          _label('Ikon'),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _icons.length,
              separatorBuilder: (_, _) => AppSpacing.smH,
              itemBuilder: (context, index) => _iconOption(_icons[index]),
            ),
          ),
          AppSpacing.md,
          _label('Warna'),
          Row(
            spacing: 12,
            children: [
              for (final tone in CategoryTone.values) _toneOption(tone),
            ],
          ),
          AppSpacing.lg,
          ShadButton(
            height: 48,
            onPressed: _submit,
            child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Kategori'),
          ),
          if (isEdit && widget.onDelete != null) ...[
            AppSpacing.sm,
            ShadButton.ghost(
              height: 48,
              foregroundColor: colors.destructive,
              leading: const Icon(LucideIcons.trash2, size: 18),
              onPressed: _delete,
              child: const Text('Hapus Kategori'),
            ),
          ],
        ],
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

  Widget _iconOption(IconData icon) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = icon == _icon;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _icon = icon),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: selected ? colors.primary.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? colors.primary : colors.border),
        ),
        child: Icon(icon, color: selected ? colors.primary : null),
      ),
    );
  }

  Widget _toneOption(CategoryTone tone) {
    final colors = ShadTheme.of(context).colorScheme;
    final color = switch (tone) {
      CategoryTone.primary => colors.primary,
      CategoryTone.secondary => colors.secondary,
      CategoryTone.tertiary => colors.tertiary,
    };
    final selected = tone == _tone;

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() => _tone = tone),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? colors.foreground : Colors.transparent,
            width: 3,
          ),
        ),
        child: selected
            ? const Icon(LucideIcons.check, size: 18, color: Colors.white)
            : null,
      ),
    );
  }
}
