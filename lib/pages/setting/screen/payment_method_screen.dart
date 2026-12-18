import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/payment_method_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/pay_method.dart';
import 'package:warunika/pages/setting/widgets/payment_method_sheet.dart';

class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({super.key});

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  final _repo = PaymentMethodRepository();
  List<PayMethod> _methods = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await _repo.getAll();
      if (!mounted) return;
      setState(() {
        _methods = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast(
        'Terjadi kesalahan',
        'Gagal memuat metode pembayaran',
        error: true,
      );
    }
  }

  void _toast(String title, String message, {bool error = false}) {
    final toast = error
        ? ShadToast.destructive(title: Text(title), description: Text(message))
        : ShadToast(title: Text(title), description: Text(message));
    ShadToaster.of(context).show(toast);
  }

  bool _isDuplicate(String name, {String? exceptId}) => _methods.any(
    (m) => m.id != exceptId && m.name.toLowerCase() == name.toLowerCase(),
  );

  Future<void> _add() async {
    final result = await showPaymentMethodSheet(
      context,
      isDuplicate: _isDuplicate,
    );
    if (result == null || !mounted) return;

    try {
      await _repo.insert(result);
    } on DuplicateMethodException {
      _toast('Gagal', 'Metode ${result.name} sudah ada', error: true);
      return;
    }

    await _load();
    if (mounted) _toast('Berhasil', '${result.name} ditambahkan');
  }

  Future<void> _edit(PayMethod method) async {
    final result = await showPaymentMethodSheet(
      context,
      initial: method,
      isDuplicate: (name) => _isDuplicate(name, exceptId: method.id),
      onDelete: () => _delete(method),
    );
    if (result == null || !mounted) return;

    try {
      await _repo.update(result);
    } on DuplicateMethodException {
      _toast('Gagal', 'Metode ${result.name} sudah ada', error: true);
      return;
    } on LastActiveMethodException {
      _toast(
        'Tidak bisa dinonaktifkan',
        'Minimal satu metode pembayaran harus aktif',
        error: true,
      );
      return;
    }

    await _load();
    if (mounted) _toast('Berhasil', '${result.name} diperbarui');
  }

  Future<bool> _delete(PayMethod method) async {
    // Pengecekan cepat di layar. Repository tetap menjaganya juga
    final activeCount = _methods.where((m) => m.isActive).length;
    if (method.isActive && activeCount <= 1) {
      _toast(
        'Tidak bisa dihapus',
        'Minimal satu metode pembayaran harus aktif',
        error: true,
      );
      return false;
    }

    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: const Text('Hapus metode?'),
        description: Text(
          '${method.name} akan dihapus. Riwayat transaksi tidak berubah.',
        ),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;

    try {
      await _repo.delete(method.id);
    } on LastActiveMethodException {
      _toast(
        'Tidak bisa dihapus',
        'Minimal satu metode pembayaran harus aktif',
        error: true,
      );
      return false;
    }

    await _load();
    if (mounted) _toast('Berhasil', '${method.name} berhasil dihapus');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Metode Pembayaran',
          style: AppTypography.getText(
            size: 17,
            weight: AppTypography.bold,
            color: colors.foreground,
          ),
        ),
        actions: [
          ShadButton(
            size: ShadButtonSize.sm,
            leading: const Icon(LucideIcons.plus, size: 16),
            onPressed: _add,
            child: const Text('Tambah'),
          ),
          AppSpacing.mdH,
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _methods.length,
              separatorBuilder: (_, _) => AppSpacing.sm,
              itemBuilder: (context, index) => _card(_methods[index]),
            ),
    );
  }

  Widget _card(PayMethod method) {
    final colors = ShadTheme.of(context).colorScheme;
    final detail = [
      if (method.isCash) 'Tunai',
      if (method.note.isNotEmpty) method.note,
    ].join(' • ');

    return Opacity(
      opacity: method.isActive ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(method.icon, color: colors.primary),
            ),
            AppSpacing.mdH,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          method.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.getText(
                            size: 15,
                            weight: AppTypography.semibold,
                            color: colors.foreground,
                          ),
                        ),
                      ),
                      if (!method.isActive) ...[
                        AppSpacing.smH,
                        const ShadBadge.secondary(child: Text('Nonaktif')),
                      ],
                    ],
                  ),
                  if (detail.isNotEmpty) ...[
                    AppSpacing.xs,
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.getText(
                        size: 12,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AppSpacing.smH,
            ShadIconButton.outline(
              icon: const Icon(LucideIcons.pencil, size: 18),
              onPressed: () => _edit(method),
            ),
          ],
        ),
      ),
    );
  }
}
