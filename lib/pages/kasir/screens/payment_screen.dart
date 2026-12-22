import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/notification_repository.dart';
import 'package:warunika/core/database/payment_method_repository.dart';
import 'package:warunika/core/database/promo_repository.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/models/pay_method.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/promo.dart';
import 'package:warunika/models/tax_settings.dart';
import 'package:warunika/components/thousands_formatter.dart';
import 'package:warunika/core/database/sale_repository.dart';
import 'package:warunika/core/printing/printer_service.dart';
import 'package:warunika/core/printing/receipt_service.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/core/share/share_text.dart';
import 'package:warunika/pages/kasir/widgets/payment_success_sheet.dart';
import 'package:warunika/pages/kasir/widgets/whatsapp_sheet.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.cart});

  final List<CartItem> cart;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _settingsRepo = SettingsRepository();
  final _methodRepo = PaymentMethodRepository();
  final _promoRepo = PromoRepository();
  final _saleRepo = SaleRepository();
  final _cashController = TextEditingController();
  final _receipt = ReceiptService();

  TaxSettings _settings = const TaxSettings();
  List<PayMethod> _methods = [];
  List<Promo> _promos = [];
  PayMethod? _method;
  Promo? _promo;
  bool _ready = false;
  bool _saving = false;

  int get _discount => _promo?.discountFor(widget.cart.subtotal) ?? 0;

  PriceBreakdown get _b =>
      _settings.calculate(subtotal: widget.cart.subtotal, discount: _discount);

  int get _total => _b.total;
  int get _paid => parseThousands(_cashController.text) ?? 0;
  int get _change => _paid - _total;

  bool get _canPay {
    final method = _method;
    return !_saving &&
        widget.cart.isNotEmpty &&
        method != null &&
        (!method.isCash || _paid >= _total);
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  void _toast(String title, String message, {bool error = false}) {
    final toast = error
        ? ShadToast.destructive(title: Text(title), description: Text(message))
        : ShadToast(title: Text(title), description: Text(message));
    ShadToaster.of(context).show(toast);
  }

  Future<void> _loadAll() async {
    try {
      final settings = await _settingsRepo.getTaxSettings();
      final methods = await _methodRepo.getAll(onlyActive: true);
      final promos = await _promoRepo.getAll(onlyActive: true);
      if (!mounted) return;

      setState(() {
        _settings = settings;
        _methods = methods;
        _method = methods.firstOrNull;
        _promos = promos;
        _ready = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _ready = true);
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Terjadi kesalahan'),
          description: const Text('Gagal memuat pengaturan pembayaran'),
        ),
      );
    }
  }

  void _setCash(int value) {
    setState(() => _cashController.text = formatThousands(value));
  }

  Future<void> _reloadSettings() async {
    try {
      final s = await _settingsRepo.getTaxSettings();
      if (mounted) setState(() => _settings = s);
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
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text('Pilih Promo / Diskon', size: 16, bold: true),
            AppSpacing.md,
            if (_promos.isEmpty)
              _text(
                'Belum ada promo aktif. Tambahkan di Pengaturan > Diskon & Promo.',
                size: 13,
                color: colors.mutedForeground,
              ),
            for (final promo in _promos)
              Card(
                color: colors.muted,
                elevation: 0,
                child: ListTile(
                  enabled: promo.isApplicable(subtotal),
                  title: _text(promo.code, bold: true),
                  subtitle: promo.summary.isEmpty
                      ? null
                      : _text(promo.summary, size: 12),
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

  Future<void> _shareReceipt(Sale sale) async {
    try {
      final store = await _settingsRepo.getStoreProfile();
      final receipt = await _settingsRepo.getReceiptSettings();
      if (!mounted) return;

      await showWhatsAppSheet(
        context,
        title: 'Kirim nota via WhatsApp',
        message: ShareText.sale(sale, store, footer: receipt.footer),
      );
    } catch (_) {
      if (mounted) {
        _toast('Terjadi kesalahan', 'Gagal menyiapkan nota', error: true);
      }
    }
  }

  Future<void> _afterPaid(Sale sale, String message) async {
    var hasPrinter = false;
    var autoPrinted = false;

    try {
      final r = await _settingsRepo.getReceiptSettings();
      hasPrinter = r.hasPrinter;

      // Cetak otomatis berjalan lebih dulu. Layar sukses tetap muncul sesudahnya
      if (r.autoPrint && r.hasPrinter && mounted) {
        await _printReceipt(sale);
        autoPrinted = true;
      }
    } catch (_) {
      // Tanpa pengaturan, anggap printer belum ada
    }

    if (!mounted) return;

    await showPaymentSuccessSheet(
      context,
      sale: sale,
      message: message,
      canPrint: hasPrinter,
      printedAlready: autoPrinted,
      onPrint: () => _printReceipt(sale),
      onShare: () => _shareReceipt(sale),
    );

    if (mounted) Navigator.pop(context);
  }

  Future<void> _printReceipt(Sale sale) async {
    String? problem;

    try {
      await _receipt.printSale(sale);
    } on PrintException catch (e) {
      problem = e.message;
    } catch (e, st) {
      debugPrint('CETAK STRUK GAGAL: $e\n$st');
      problem = 'Terjadi kesalahan: $e';
    }

    if (problem == null || !mounted) return;

    // Simpan notifikasi kegagalan cetak.
    try {
      await NotificationRepository().notifyPrintFailed(sale, problem);
    } catch (_) {
      // Notifikasi tidak boleh mengganggu alur pembayaran.
    }

    if (!mounted) return;

    await showShadDialog<void>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: const Text('Struk gagal dicetak'),
        description: Text(
          '$problem\n\n'
          'Transaksi sudah tersimpan. '
          'Struk bisa dicetak ulang dari Riwayat.',
        ),
        actions: [
          ShadButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _finish() async {
    final method = _method;
    if (method == null) return;

    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: const Text('Selesaikan pembayaran?'),
        description: Text('${method.name} • ${rupiah(_total)}'),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ShadButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Bayar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final sale = await _saleRepo.checkout(
        cart: widget.cart,
        methodId: method.id,
        promoId: _promo?.id,
        paid: method.isCash ? _paid : null,
        expectedTotal: _total,
      );
      if (!mounted) return;

      final message = method.isCash
          ? 'Kembalian ${rupiah(sale.change)}'
          : 'Dibayar dengan ${sale.paymentMethod}';

      widget.cart.clear();
      await _afterPaid(sale, message);
    } on TotalChangedException catch (e) {
      await _reloadSettings();
      if (mounted) {
        _toast(
          'Total berubah',
          '${e.message} Total baru ${rupiah(e.newTotal)}.',
          error: true,
        );
      }
    } on CheckoutException catch (e) {
      if (mounted) _toast('Tidak bisa menyelesaikan', e.message, error: true);
    } catch (_) {
      if (mounted) {
        _toast(
          'Terjadi kesalahan',
          'Pembayaran gagal disimpan. Coba lagi.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---------- Tampilan ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(12),
              children: [
                _summaryCard(),
                AppSpacing.lg,
                _methodSection(),
                if (_method?.isCash ?? false) ...[
                  AppSpacing.lg,
                  _cashSection(),
                ],
                AppSpacing.lg,
                ShadButton(
                  height: 50,
                  enabled: _canPay,
                  onPressed: _finish,
                  leading: const Icon(LucideIcons.circleCheck, size: 18),
                  child: const Text('Selesaikan Pembayaran'),
                ),
                AppSpacing.md,
              ],
            ),
    );
  }

  Widget _summaryCard() {
    final colors = ShadTheme.of(context).colorScheme;
    final count = widget.cart.fold<int>(0, (sum, e) => sum + e.qty);
    final b = _b;

    return Container(
      padding: const EdgeInsets.all(14),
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
          _priceRow('Subtotal', b.subtotal),
          if (_discount > 0) ...[
            AppSpacing.xs,
            _priceRow('Diskon', -_discount),
          ],
          if (b.service > 0) ...[
            AppSpacing.xs,
            _priceRow(b.serviceLabel, b.service),
          ],
          if (b.tax > 0) ...[AppSpacing.xs, _priceRow(b.taxLabel, b.tax)],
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
                if (item.options.isNotEmpty)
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(LucideIcons.tag, color: colors.primary),
      title: _text(
        _promo?.code ?? 'Tambah Promo / Diskon',
        bold: true,
        color: colors.primary,
      ),
      trailing: _promo == null
          ? Icon(LucideIcons.chevronRight, color: colors.primary)
          : IconButton(
              tooltip: 'Hapus promo',
              icon: const Icon(LucideIcons.x, size: 18),
              onPressed: () => setState(() => _promo = null),
            ),
      onTap: _pickPromo,
    );
  }

  Widget _methodCard(PayMethod method) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = method.id == _method?.id;

    return GestureDetector(
      onTap: () => setState(() => _method = method),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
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
            Text(
              method.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.getText(size: 14, color: colors.foreground),
            ),
          ],
        ),
      ),
    );
  }

  Widget _methodSection() {
    final colors = ShadTheme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _text('Metode Pembayaran', size: 16, bold: true),
        AppSpacing.sm,
        if (_methods.isEmpty)
          _text(
            'Tidak ada metode pembayaran aktif. Atur di Pengaturan.',
            size: 13,
            color: colors.mutedForeground,
          )
        else
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.7,
            children: [for (final m in _methods) _methodCard(m)],
          ),
      ],
    );
  }

  Widget _cashSection() {
    final colors = ShadTheme.of(context).colorScheme;
    final enough = _change >= 0; // uang pas (selisih 0) termasuk cukup
    final statusColor = enough ? Colors.green.shade700 : colors.destructive;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _text('Uang Diterima', bold: true),
          AppSpacing.sm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ShadButton.outline(
                onPressed: () => _setCash(_total),
                child: const Text('Uang Pas'),
              ),
              for (final nominal in [50000, 100000])
                ShadButton.outline(
                  onPressed: () => _setCash(nominal),
                  child: Text(rupiah(nominal)),
                ),
            ],
          ),
          AppSpacing.sm,
          TextField(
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
            padding: const EdgeInsets.all(12),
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
