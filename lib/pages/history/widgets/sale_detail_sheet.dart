import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/sale.dart';

Future<void> showSaleDetailSheet(
  BuildContext context, {
  required Sale sale,
  required Future<void> Function() onPrint,
  required Future<void> Function() onShare,
  Future<bool> Function()? onVoid,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _SaleDetail(
      sale: sale,
      onPrint: onPrint,
      onShare: onShare,
      onVoid: onVoid,
    ),
  );
}

class _SaleDetail extends StatefulWidget {
  const _SaleDetail({
    required this.sale,
    required this.onPrint,
    required this.onShare,
    this.onVoid,
  });

  final Sale sale;
  final Future<bool> Function()? onVoid;
  final Future<void> Function() onPrint;
  final Future<void> Function() onShare;

  @override
  State<_SaleDetail> createState() => _SaleDetailState();
}

class _SaleDetailState extends State<_SaleDetail> {
  bool _busy = false;
  bool _printing = false;

  Future<void> _print() async {
    setState(() => _printing = true);
    try {
      await widget.onPrint();
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _void() async {
    setState(() => _busy = true);
    final done = await widget.onVoid!();
    if (!mounted) return;

    if (done) {
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final s = widget.sale;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transaksi ${s.shortId}',
                      style: AppTypography.getText(
                        size: 18,
                        weight: AppTypography.bold,
                        color: colors.foreground,
                      ),
                    ),
                    Text(
                      formatDateTime(s.createdAt),
                      style: AppTypography.getText(
                        size: 13,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tutup',
                icon: const Icon(LucideIcons.x),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          if (s.isVoid) ...[
            AppSpacing.md,
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.destructive.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                s.voidedAt == null
                    ? 'Transaksi ini dibatalkan'
                    : 'Dibatalkan pada ${formatDateTime(s.voidedAt!)}',
                style: AppTypography.getText(
                  size: 13,
                  color: colors.destructive,
                ),
              ),
            ),
          ],
          AppSpacing.md,
          for (final item in s.items) _itemRow(item),
          const Divider(height: 24),
          _row('Subtotal', rupiah(s.subtotal)),
          if (s.discount > 0)
            _row(
              s.discountLabel == null
                  ? 'Diskon'
                  : 'Diskon (${s.discountLabel})',
              '-${rupiah(s.discount)}',
            ),
          if (s.service > 0)
            _row(s.serviceLabel ?? 'Biaya layanan', rupiah(s.service)),
          if (s.tax > 0) _row(s.taxLabel ?? 'Pajak', rupiah(s.tax)),
          const Divider(height: 24),
          _row('Total', rupiah(s.total), bold: true, size: 16),
          AppSpacing.sm,
          _row('Metode', s.paymentMethod),
          if (s.paid != s.total) ...[
            _row('Dibayar', rupiah(s.paid)),
            _row('Kembalian', rupiah(s.change)),
          ],
          AppSpacing.lg,
          ShadButton(
            height: 48,
            enabled: !_printing && !_busy,
            leading: const Icon(LucideIcons.printer, size: 18),
            onPressed: _print,
            child: Text(_printing ? 'Mencetak...' : 'Cetak Struk'),
          ),
          AppSpacing.sm,
          ShadButton.secondary(
            height: 48,
            enabled: !_busy,
            leading: Icon(LucideIcons.send, size: 18),
            onPressed: widget.onShare,
            child: Text('Kirim via WhatsApp'),
          ),
          if (widget.onVoid != null) ...[
            AppSpacing.lg,
            ShadButton.ghost(
              height: 48,
              enabled: !_busy,
              foregroundColor: colors.destructive,
              leading: const Icon(LucideIcons.ban, size: 18),
              onPressed: _void,
              child: Text(_busy ? 'Memproses...' : 'Batalkan Transaksi'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _itemRow(SaleItem item) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item.qty}x',
            style: AppTypography.getText(
              size: 14,
              weight: AppTypography.bold,
              color: colors.foreground,
            ),
          ),
          AppSpacing.mdH,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: AppTypography.getText(
                    size: 14,
                    color: colors.foreground,
                  ),
                ),
                if (item.options.isNotEmpty)
                  Text(
                    item.options.join(', '),
                    style: AppTypography.getText(
                      size: 12,
                      color: colors.mutedForeground,
                    ),
                  ),
              ],
            ),
          ),
          AppSpacing.smH,
          Text(
            rupiah(item.total),
            style: AppTypography.getText(
              size: 14,
              weight: AppTypography.semibold,
              color: colors.foreground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool bold = false,
    double size = 14,
  }) {
    final colors = ShadTheme.of(context).colorScheme;
    final weight = bold ? AppTypography.bold : AppTypography.regular;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.getText(
              size: size,
              weight: weight,
              color: bold ? colors.foreground : colors.mutedForeground,
            ),
          ),
          Text(
            value,
            style: AppTypography.getText(
              size: size,
              weight: weight,
              color: colors.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
