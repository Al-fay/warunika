import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.cart});

  final List<CartItem> cart;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(padding: EdgeInsets.all(12), children: [_summaryCard()]),
    );
  }

  Widget _summaryCard() {
    final colors = ShadTheme.of(context).colorScheme;
    final count = widget.cart.fold<int>(0, (sum, e) => sum + e.qty);

    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.receiptText, color: colors.primary),
              AppSpacing.smH,
              Expanded(child: _text('Ringkasan Pesanan', size: 16, bold: true)),
              _text('$count Item', color: colors.primary),
            ],
          ),
          AppSpacing.md,
          for (final item in widget.cart) _itemRow(item),
          AppSpacing.sm,
          _priceRow('Subtotal', widget.cart.subtotal),
          AppSpacing.xs,
          _priceRow('Pajak (PB1 10%)', widget.cart.tax),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _text('Total Tagihan', size: 16),
              _text(
                rupiah(widget.cart.grandTotal),
                size: 22,
                bold: true,
                color: colors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, int value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [_text(label), _text(rupiah(value))],
    );
  }

  Widget _text(
    String value, {
    double size = 14,
    bool bold = false,
    Color? color,
  }) {
    return Text(
      value,
      style: AppTypography.getText(
        size: size,
        weight: bold ? AppTypography.bold : AppTypography.regular,
        color: color ?? ShadTheme.of(context).colorScheme.foreground,
      ),
    );
  }

  Widget _itemRow(CartItem item) {
    final colors = ShadTheme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _text('${item.qty}x', bold: true),
          AppSpacing.mdH,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _text(item.product.name),
                _text(
                  item.options.join(', '),
                  size: 12,
                  color: colors.mutedForeground,
                ),
              ],
            ),
          ),
          AppSpacing.smH,
          _text(rupiah(item.total), bold: true),
        ],
      ),
    );
  }
}
