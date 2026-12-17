import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/components/thousands_formatter.dart';
import 'package:warunika/core/database/promo_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/promo.dart';

enum PaymentMethod {
  cash('Tunai', LucideIcons.banknote),
  qris('QRIS', LucideIcons.qrCode),
  transfer('Transfer Bank', LucideIcons.landmark),
  card('Kartu Debit/Kredit', LucideIcons.creditCard);

  const PaymentMethod(this.label, this.icon);

  final String label;
  final IconData icon;
}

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
      body: ListView(
        padding: EdgeInsets.all(12),
        children: [
          _summaryCard(),
          AppSpacing.lg,
          _methodSection(),
          if (_method == PaymentMethod.cash) ...[AppSpacing.lg, _cashStation()],
          AppSpacing.lg,
          ShadButton(
            height: 50,
            enabled: _canPay,
            onPressed: _finish,
            leading: Icon(LucideIcons.circleCheck, size: 18),
            child: Text('Selesaikan Pembayaran'),
          ),
        ],
      ),
    );
  }

  Promo? _promo;
  PaymentMethod _method = PaymentMethod.cash;
  final _cashController = TextEditingController();
  final _promoRepo = PromoRepository();

  List<Promo> _promos = [];

  int get _discount => _promo?.discountFor(widget.cart.subtotal) ?? 0;
  int get _tax => ((widget.cart.subtotal - _discount) * 0.1).round();
  int get _total => widget.cart.subtotal - _discount + _tax;

  int get _paid => parseThousands(_cashController.text) ?? 0;
  int get _change => _paid - _total;

  bool get _canPay =>
      widget.cart.isNotEmpty &&
      (_method != PaymentMethod.cash || _paid >= _total);

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadPromos();
  }

  void _setCash(int value) {
    setState(() => _cashController.text = formatThousands(value));
  }

  Future<void> _loadPromos() async {
    try {
      final list = await _promoRepo.getAll(onlyActive: true);
      if (!mounted) return;
      setState(() => _promos = list);
    } catch (_) {}
  }

  Future<void> _pickPromo() async {
    final colors = ShadTheme.of(context).colorScheme;
    final subtotal = widget.cart.subtotal;

    final picked = await showModalBottomSheet<Promo>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: colors.card,
      builder: (sheetContext) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text('Pilih Promo / Diskon', size: 16, bold: true),
            AppSpacing.md,
            for (final promo in _promos)
              Card(
                color: colors.muted,
                elevation: 0,
                child: ListTile(
                  enabled: promo.isApplicable(subtotal),
                  title: _text(promo.code, bold: true),
                  subtitle: promo.summary.isEmpty
                      ? null
                      : _text(promo.description, size: 12),
                  trailing: _text(promo.label, bold: true),
                  onTap: promo.isApplicable(subtotal)
                      ? () => Navigator.pop(sheetContext, promo)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _promo = picked);
  }

  Future<void> _finish() async {
    final confirmed = await showShadDialog(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: Text("Selesaikan Pembayaran?"),
        description: Text('${_method.label} - ${rupiah(_total)}'),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Batal'),
          ),
          ShadButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text("Ya, Bayar"),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final message = _method == PaymentMethod.cash
        ? 'Kembalian ${rupiah(_change)}'
        : 'Dibayar dengan ${_method.label}';

    widget.cart.clear();

    ShadToaster.of(context).show(
      ShadToast(title: Text("Pembayaran Berhasil"), description: Text(message)),
    );
    Navigator.pop(context);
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
          _promoButton(),
          AppSpacing.sm,
          _priceRow('Subtotal', widget.cart.subtotal),
          if (_promo != null) ...[
            AppSpacing.xs,
            _priceRow('Diskon', -_discount),
          ],
          AppSpacing.xs,
          _priceRow('Pajak (PB1 10%)', _tax),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _text('Total Tagihan', size: 16),
              _text(
                rupiah(_total),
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

  Widget _promoButton() {
    final colors = ShadTheme.of(context).colorScheme;

    return ListTile(
      tileColor: colors.primary.withValues(alpha: 0.07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(12),
      ),
      leading: Icon(LucideIcons.tag, color: colors.primary),
      title: _text(
        _promo?.code ?? 'Tambah Promo / Diskon',
        bold: true,
        color: colors.primary,
      ),
      trailing: _promo == null
          ? Icon(LucideIcons.chevronRight, color: colors.primary)
          : IconButton(
              tooltip: 'Hapup Promo',
              icon: Icon(LucideIcons.x, size: 18),
              onPressed: () => setState(() => _promo = null),
            ),
      onTap: _pickPromo,
    );
  }

  Widget _methodCard(PaymentMethod method) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = method == _method;

    return GestureDetector(
      onTap: () => setState(() => _method = method),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? colors.primary.withValues(alpha: 0.08)
              : colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? colors.primary : colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(method.icon, color: selected ? colors.primary : null),
                if (selected)
                  Icon(LucideIcons.circleCheck, color: colors.primary),
              ],
            ),
            _text(method.label),
          ],
        ),
      ),
    );
  }

  Widget _methodSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _text('Metode Pembayaran', size: 16, bold: true),
        AppSpacing.sm,
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            for (final method in PaymentMethod.values) _methodCard(method),
          ],
        ),
      ],
    );
  }

  Widget _cashStation() {
    final colors = ShadTheme.of(context).colorScheme;
    final enough = _change > 0;
    final statusColor = enough ? Colors.green.shade700 : colors.destructive;

    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _text("Uang Diterima", bold: true),
          AppSpacing.sm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ShadButton.outline(
                onPressed: () => _setCash(_total),
                child: Text("Uang Pas"),
              ),
              for (final nominal in [50000, 100000])
                ShadButton.outline(
                  onPressed: () => _setCash(nominal),
                  child: Text(rupiah(nominal)),
                ),
            ],
          ),
          AppSpacing.sm,
          TextFormField(
            controller: _cashController,
            keyboardType: TextInputType.number,
            inputFormatters: [const ThousandsFormatter()],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              prefixText: 'Rp ',
              hintText: '0',
              border: OutlineInputBorder(),
            ),
          ),
          AppSpacing.sm,
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _text(enough ? 'Kembalian' : 'Kurang', color: statusColor),
                _text(
                  rupiah(_change.abs()),
                  size: 18,
                  bold: true,
                  color: statusColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
