import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/models/product.dart';

import 'quantity_stepper.dart';
import 'square_icon_button.dart';

/// Modal dari bawah. Mengembalikan CartItem, atau null jika ditutup.
Future<CartItem?> showProductOptionSheet(
  BuildContext context, {
  required Product product,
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
    builder: (_) => _ProductOptionSheet(product: product, maxQty: maxQty),
  );
}

// Data contoh. Nanti ganti dengan opsi dari API per produk.
const _sizes = {'Reguler (12 oz)': 0, 'Large (16 oz)': 4000};
const _sugars = ['0%', '50%', '100%', 'Extra'];
const _ices = ['No Ice', 'Less Ice', 'Normal Ice'];
const _toppings = {'Grass Jelly': 3000, 'Coffee Jelly': 4000, 'Boba': 4000};
const _promos = {'Tanpa promo': 0, 'Potongan Rp 2.000': 2000};

class _ProductOptionSheet extends StatefulWidget {
  const _ProductOptionSheet({required this.product, required this.maxQty});

  final Product product;
  final int maxQty;

  @override
  State<_ProductOptionSheet> createState() => _ProductOptionSheetState();
}

class _ProductOptionSheetState extends State<_ProductOptionSheet> {
  String _size = _sizes.keys.first;
  String _sugar = '100%';
  String _ice = 'Normal Ice';
  String _promo = _promos.keys.first;
  final Set<String> _selectedToppings = {};
  int _qty = 1;

  int get _unitPrice =>
      widget.product.price +
      _sizes[_size]! +
      _selectedToppings.fold<int>(0, (sum, t) => sum + _toppings[t]!) -
      _promos[_promo]!;

  void _submit() {
    Navigator.pop(
      context,
      CartItem(
        product: widget.product,
        unitPrice: _unitPrice,
        qty: _qty,
        options: [
          _size,
          'Gula $_sugar',
          _ice,
          // urutan mengikuti daftar topping agar item yang sama bisa digabung
          ..._toppings.keys.where(_selectedToppings.contains),
          if (_promos[_promo]! > 0) _promo,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 13, color: colors.mutedForeground);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        widget.product.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text('Stok ${widget.product.stock}', style: muted),
                      Text(widget.product.description, style: muted),
                      Text(
                        rupiah(widget.product.price),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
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
          ),
          Divider(height: 1, color: colors.border),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                _title('UKURAN (SIZE)', 'Wajib • Pilih 1'),
                Row(
                  spacing: 8,
                  children: [
                    for (final e in _sizes.entries)
                      Expanded(
                        child: _box(
                          '${e.key}\n+${rupiah(e.value)}',
                          _size == e.key,
                          () => setState(() => _size = e.key),
                        ),
                      ),
                  ],
                ),
                _title('TINGKAT GULA', 'Wajib • Pilih 1'),
                _choices(_sugars, _sugar, (v) => _sugar = v),
                _title('TINGKAT ES', 'Wajib • Pilih 1'),
                _choices(_ices, _ice, (v) => _ice = v),
                _title('TAMBAHAN / TOPPING', 'Opsional • Pilih banyak'),
                for (final e in _toppings.entries)
                  CheckboxListTile(
                    value: _selectedToppings.contains(e.key),
                    onChanged: (checked) => setState(() {
                      checked!
                          ? _selectedToppings.add(e.key)
                          : _selectedToppings.remove(e.key);
                    }),
                    title: Text(e.key, style: const TextStyle(fontSize: 14)),
                    secondary: Text('+${rupiah(e.value)}', style: muted),
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: colors.primary,
                    checkColor: colors.primaryForeground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                _title('DISKON / PROMO ITEM', 'Opsional'),
                _choices(_promos.keys.toList(), _promo, (v) => _promo = v),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 25, 20, 25),
            child: Row(
              spacing: 10,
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
                    onPressed: widget.maxQty > 0 ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.primaryForeground,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Tambah ke Pesanan • ${rupiah(_unitPrice * _qty)}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _title(String title, String hint) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            hint,
            style: TextStyle(
              fontSize: 12,
              color: hint.startsWith('Wajib')
                  ? colors.primary
                  : colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _choices(
    List<String> values,
    String selected,
    ValueChanged<String> onPick,
  ) {
    return Row(
      spacing: 8,
      children: [
        for (final value in values)
          Expanded(
            child: _box(
              value,
              value == selected,
              () => setState(() => onPick(value)),
            ),
          ),
      ],
    );
  }

  Widget _box(String text, bool selected, VoidCallback onTap) {
    final colors = ShadTheme.of(context).colorScheme;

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
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      color: selected ? colors.primary : colors.foreground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
