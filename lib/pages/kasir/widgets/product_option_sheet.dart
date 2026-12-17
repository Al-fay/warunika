import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/product_option.dart';
import 'package:warunika/pages/kasir/widgets/quantity_stepper.dart';
import 'package:warunika/pages/kasir/widgets/square_icon_button.dart';

Future<CartItem?> showProductOptionSheet(
  BuildContext context, {
  required Product product,
  required List<OptionGroup> groups,
  required int maxQty,
}) {
  return showModalBottomSheet<CartItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 350),
      reverseDuration: Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        _ProductOptionSheet(product: product, groups: groups, maxQty: maxQty),
  );
}

class _ProductOptionSheet extends StatefulWidget {
  const _ProductOptionSheet({
    required this.product,
    required this.groups,
    required this.maxQty,
  });

  final Product product;
  final List<OptionGroup> groups;
  final int maxQty;

  @override
  State<_ProductOptionSheet> createState() => _ProductOptionSheetState();
}

class _ProductOptionSheetState extends State<_ProductOptionSheet> {
  // id grup -> kumpulan id pilihan yang dipilih. Awalnya: pilihan bawaan
  late final Map<String, Set<String>> _picked = {
    for (final g in widget.groups)
      g.id: {
        for (final c in g.choices)
          if (c.isDefault) c.id,
      },
  };
  int _qty = 1;

  List<OptionChoice> get _selected => [
    for (final g in widget.groups)
      for (final c in g.choices)
        if (_picked[g.id]!.contains(c.id)) c,
  ];

  int get _unitPrice =>
      widget.product.price +
      _selected.fold<int>(0, (sum, c) => sum + c.extraPrice);

  // Grup wajib pertama yang belum dipilih. null = semua sudah terisi
  OptionGroup? get _missing => widget.groups
      .where((g) => g.isRequired && _picked[g.id]!.isEmpty)
      .firstOrNull;

  void _toggle(OptionGroup group, OptionChoice choice) {
    setState(() {
      final set = _picked[group.id]!;

      if (group.allowMultiple) {
        if (set.contains(choice.id)) {
          set.remove(choice.id);
        } else {
          set.add(choice.id);
        }
      } else if (set.contains(choice.id)) {
        // Pilih satu: ketuk lagi membatalkan, kecuali grupnya wajib
        if (!group.isRequired) set.clear();
      } else {
        set
          ..clear()
          ..add(choice.id);
      }
    });
  }

  void _submit() {
    Navigator.pop(
      context,
      CartItem(
        product: widget.product,
        unitPrice: _unitPrice,
        qty: _qty,
        // Urutan mengikuti urutan grup, jadi pilihan yang sama selalu
        // menghasilkan daftar yang sama dan bisa digabung di keranjang
        options: _selected.map((c) => c.name).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final missing = _missing;
    final canAdd = widget.maxQty > 0 && missing == null;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _header(),
          Divider(height: 1, color: colors.border),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (widget.groups.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      'Produk ini tidak punya pilihan varian.',
                      style: AppTypography.getText(
                        size: 13,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ),
                for (final g in widget.groups) _groupSection(g),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          _footer(canAdd, missing),
        ],
      ),
    );
  }

  Widget _header() {
    final colors = ShadTheme.of(context).colorScheme;
    final p = widget.product;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: AppTypography.getText(
                    size: 18,
                    weight: AppTypography.bold,
                    color: colors.foreground,
                  ),
                ),
                AppSpacing.xs,
                Text(
                  'Stok ${p.stock}',
                  style: AppTypography.getText(
                    size: 13,
                    color: colors.mutedForeground,
                  ),
                ),
                if (p.description.isNotEmpty)
                  Text(
                    p.description,
                    style: AppTypography.getText(
                      size: 13,
                      color: colors.mutedForeground,
                    ),
                  ),
                AppSpacing.xs,
                Text(
                  rupiah(p.price),
                  style: AppTypography.getText(
                    size: 16,
                    weight: AppTypography.bold,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
          ),
          SquareIconButton(
            icon: LucideIcons.x,
            label: 'Tutup',
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _groupSection(OptionGroup g) {
    final colors = ShadTheme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  g.name,
                  style: AppTypography.getText(
                    size: 13,
                    weight: AppTypography.bold,
                    color: colors.foreground,
                  ),
                ),
              ),
              Text(
                '${g.isRequired ? 'Wajib' : 'Opsional'} • '
                '${g.allowMultiple ? 'Pilih banyak' : 'Pilih 1'}',
                style: AppTypography.getText(
                  size: 12,
                  color: g.isRequired ? colors.primary : colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
        // Wrap: pilihan yang banyak turun ke baris berikutnya, tidak overflow
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final c in g.choices) _choice(g, c)],
        ),
      ],
    );
  }

  Widget _choice(OptionGroup g, OptionChoice c) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = _picked[g.id]!.contains(c.id);

    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: selected ? 0.08 : 0),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? colors.primary : colors.border),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _toggle(g, c),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        c.name,
                        style: AppTypography.getText(
                          size: 13,
                          weight: selected
                              ? AppTypography.bold
                              : AppTypography.regular,
                          color: selected ? colors.primary : colors.foreground,
                        ),
                      ),
                    ),
                    if (c.extraPrice > 0) ...[
                      AppSpacing.xsH,
                      Text(
                        '+${rupiah(c.extraPrice)}',
                        style: AppTypography.getText(
                          size: 12,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _footer(bool canAdd, OptionGroup? missing) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            width: 128,
            child: QuantityStepper(
              qty: _qty,
              onMinus: _qty > 1 ? () => setState(() => _qty--) : null,
              onPlus: _qty < widget.maxQty
                  ? () => setState(() => _qty++)
                  : null,
            ),
          ),
          Expanded(
            child: FilledButton(
              onPressed: canAdd ? _submit : null,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.primaryForeground,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                widget.maxQty <= 0
                    ? 'Stok habis'
                    : missing != null
                    ? 'Pilih ${missing.name}'
                    : 'Tambah • ${rupiah(_unitPrice * _qty)}',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
