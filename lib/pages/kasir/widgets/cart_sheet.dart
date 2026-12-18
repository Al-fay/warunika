import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/kasir/widgets/quantity_stepper.dart';
import 'package:warunika/pages/kasir/widgets/square_icon_button.dart';
import 'package:warunika/models/tax_settings.dart';

Future<void> showCartSheet(
  BuildContext context, {
  required List<CartItem> cart,
  required VoidCallback onChanged,
  required Future<void> Function(Product product) onAddVariant,
  required ValueChanged<int> onPay,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => CartSheet(
      cart: cart,
      onChanged: onChanged,
      onAddVariant: onAddVariant,
      onPay: onPay,
    ),
  );
}

class CartSheet extends StatefulWidget {
  const CartSheet({
    super.key,
    required this.cart,
    required this.onChanged,
    required this.onAddVariant,
    required this.onPay,
  });

  final List<CartItem> cart;
  final VoidCallback onChanged;
  final Future<void> Function(Product product) onAddVariant;
  final ValueChanged<int> onPay;

  @override
  State<CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<CartSheet> {
  final _settingsRepo = SettingsRepository();
  TaxSettings _tax = const TaxSettings();

  @override
  void initState() {
    super.initState();
    _loadTax();
  }

  Future<void> _loadTax() async {
    try {
      final s = await _settingsRepo.getTaxSettings();
      if (mounted) setState(() => _tax = s);
    } catch (_) {}
  }

  void _update(VoidCallback change) {
    setState(change);
    widget.onChanged();
  }

  bool _canAdd(CartItem item) {
    final used = widget.cart
        .where((e) => e.product.id == item.product.id)
        .fold<int>(0, (sum, e) => sum + e.qty);
    return used < item.product.stock;
  }

  Future<void> _addVariant(Product product) async {
    await widget.onAddVariant(product);
    if (mounted) setState(() {});
  }

  Future<void> _confirmDelete({
    required String title,
    required String message,
    required String successMessage,
    required VoidCallback onConfirm,
  }) async {
    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: Text(title),
        description: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(message),
        ),
        actions: [
          ShadButton.outline(
            child: const Text('Batal'),
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          ShadButton.destructive(
            child: const Text('Hapus'),
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    _update(onConfirm);

    ShadToaster.of(context).show(
      ShadToast(
        title: const Text('Berhasil'),
        description: Text(successMessage),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.cart.fold<int>(0, (sum, item) => sum + item.qty);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _header(count),
          AppSpacing.sm,
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: widget.cart.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) => _itemTile(widget.cart[index]),
            ),
          ),
          _summary(),
        ],
      ),
    );
  }

  Widget _header(int count) {
    final colors = ShadTheme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            'Keranjang Pesanan',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.getText(
              size: 18,
              weight: AppTypography.bold,
              color: colors.foreground,
            ),
          ),
        ),
        AppSpacing.smH,
        ShadBadge.secondary(child: Text('$count item')),
        TextButton(
          onPressed: widget.cart.isEmpty
              ? null
              : () => _confirmDelete(
                  title: 'Kosongkan keranjang?',
                  message: 'Semua item di keranjang akan dihapus.',
                  successMessage: 'Keranjang sudah dikosongkan',
                  onConfirm: widget.cart.clear,
                ),
          child: Text(
            'Kosongkan',
            style: AppTypography.getText(
              size: 13,
              weight: AppTypography.semibold,
              color: colors.primary,
            ),
          ),
        ),
        SquareIconButton(
          icon: LucideIcons.x,
          label: 'Tutup',
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _itemTile(CartItem item) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: AppTypography.getText(
                    size: 14,
                    weight: AppTypography.semibold,
                    color: colors.foreground,
                  ),
                ),
                AppSpacing.xs,
                Text(
                  item.options.join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.getText(
                    size: 12,
                    color: colors.mutedForeground,
                  ),
                ),
                AppSpacing.xs,
                Text(
                  rupiah(item.unitPrice),
                  style: AppTypography.getText(
                    size: 15,
                    weight: AppTypography.bold,
                    color: colors.primary,
                  ),
                ),
                AppSpacing.sm,
                OutlinedButton.icon(
                  onPressed: _canAdd(item)
                      ? () => _addVariant(item.product)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.primary,
                    backgroundColor: colors.primary.withValues(alpha: 0.05),
                    side: BorderSide(
                      color: colors.primary.withValues(alpha: 0.2),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(LucideIcons.plus, size: 24),
                  label: Text(
                    'Varian Lain',
                    style: AppTypography.getText(
                      size: 12,
                      weight: AppTypography.semibold,
                      color: colors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 128,
            child: QuantityStepper(
              qty: item.qty,
              onMinus: item.qty > 1 ? () => _update(() => item.qty--) : null,
              onPlus: _canAdd(item) ? () => _update(() => item.qty++) : null,
            ),
          ),
          IconButton(
            tooltip: "Hapus",
            onPressed: () => _confirmDelete(
              title: 'Hapus produk?',
              message: '${item.product.name} akan dihapus dari keranjang.',
              successMessage: '${item.product.name} berhasil dihapus',
              onConfirm: () => widget.cart.remove(item),
            ),
            icon: Icon(LucideIcons.trash2, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _summary() {
    final colors = ShadTheme.of(context).colorScheme;
    final b = _tax.calculate(subtotal: widget.cart.subtotal);
    final small = AppTypography.getText(
      size: 12,
      color: colors.mutedForeground,
    );

    Widget line(String label, int value) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: small),
          Text(rupiah(value), style: small),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        AppSpacing.sm,
        line('Subtotal', b.subtotal),
        if (b.service > 0) line(b.serviceLabel, b.service),
        if (b.tax > 0) line(b.taxLabel, b.tax),
        AppSpacing.sm,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total Pembayaran',
              style: AppTypography.getText(size: 14, color: colors.foreground),
            ),
            Text(
              rupiah(b.total),
              style: AppTypography.getText(
                size: 18,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
          ],
        ),
        AppSpacing.xs,
        Text('Promo dipilih di halaman pembayaran', style: small),
        AppSpacing.md,
        FilledButton(
          onPressed: widget.cart.isEmpty
              ? null
              : () {
                  Navigator.pop(context);
                  widget.onPay(b.total);
                },
          style: FilledButton.styleFrom(
            backgroundColor: colors.primary,
            foregroundColor: colors.primaryForeground,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            'Lanjut ke Pembayaran • ${rupiah(b.total)}',
            style: AppTypography.getText(
              size: 14,
              weight: AppTypography.semibold,
              color: colors.primaryForeground,
            ),
          ),
        ),
      ],
    );
  }
}
