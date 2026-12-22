import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/sale.dart';

Future<void> showPaymentSuccessSheet(
  BuildContext context, {
  required Sale sale,
  required String message,
  required bool canPrint,
  required bool printedAlready,
  required Future<void> Function() onPrint,
  required Future<void> Function() onShare,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false, // tidak tertutup karena ketukan di luar
    enableDrag: false,
    useSafeArea: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PaymentSuccess(
      sale: sale,
      message: message,
      canPrint: canPrint,
      printedAlready: printedAlready,
      onPrint: onPrint,
      onShare: onShare,
    ),
  );
}

class _PaymentSuccess extends StatefulWidget {
  const _PaymentSuccess({
    required this.sale,
    required this.message,
    required this.canPrint,
    required this.printedAlready,
    required this.onPrint,
    required this.onShare,
  });

  final Sale sale;
  final String message;
  final bool canPrint;
  final bool printedAlready;
  final Future<void> Function() onPrint;
  final Future<void> Function() onShare;

  @override
  State<_PaymentSuccess> createState() => _PaymentSuccessState();
}

class _PaymentSuccessState extends State<_PaymentSuccess> {
  late bool _printed = widget.printedAlready;
  bool _printing = false;

  Future<void> _print() async {
    setState(() => _printing = true);
    try {
      await widget.onPrint();
      if (mounted) setState(() => _printed = true);
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final green = Colors.green.shade700;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: CircleAvatar(
              radius: 30,
              backgroundColor: green.withValues(alpha: 0.12),
              child: Icon(LucideIcons.circleCheck, size: 34, color: green),
            ),
          ),
          AppSpacing.md,
          Text(
            'Pembayaran berhasil',
            textAlign: TextAlign.center,
            style: AppTypography.getText(
              size: 18,
              weight: AppTypography.bold,
              color: colors.foreground,
            ),
          ),
          AppSpacing.xs,
          Text(
            rupiah(widget.sale.total),
            textAlign: TextAlign.center,
            style: AppTypography.getText(
              size: 28,
              weight: AppTypography.bold,
              color: colors.primary,
            ),
          ),
          AppSpacing.xs,
          Text(
            widget.message,
            textAlign: TextAlign.center,
            style: AppTypography.getText(
              size: 13,
              color: colors.mutedForeground,
            ),
          ),
          AppSpacing.lg,
          if (widget.canPrint) ...[
            ShadButton.outline(
              height: 48,
              enabled: !_printing,
              leading: const Icon(LucideIcons.printer, size: 18),
              onPressed: _print,
              child: Text(
                _printing
                    ? 'Mencetak...'
                    : (_printed ? 'Cetak Ulang' : 'Cetak Struk'),
              ),
            ),
            AppSpacing.sm,
          ],
          ShadButton.secondary(
            height: 48,
            leading: const Icon(LucideIcons.send, size: 18),
            onPressed: widget.onShare,
            child: const Text('Kirim Nota via WhatsApp'),
          ),
          if (!widget.canPrint) ...[
            AppSpacing.sm,
            Text(
              'Printer belum diatur. Atur di Pengaturan > Printer & Struk Belanja.',
              textAlign: TextAlign.center,
              style: AppTypography.getText(
                size: 12,
                color: colors.mutedForeground,
              ),
            ),
          ],
          AppSpacing.md,
          ShadButton(
            height: 48,
            onPressed: () => Navigator.pop(context),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }
}
