import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/promo_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/promo.dart';
import 'package:warunika/pages/promo/widgets/promo_form_sheet.dart';

class PromoScreen extends StatefulWidget {
  const PromoScreen({super.key});

  @override
  State<PromoScreen> createState() => _PromoScreenState();
}

class _PromoScreenState extends State<PromoScreen> {
  final _repo = PromoRepository();
  List<Promo> _promos = [];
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
        _promos = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Terjadi kesalahan', 'Gagal memuat promo', error: true);
    }
  }

  void _toast(String title, String message, {bool error = false}) {
    final toast = error
        ? ShadToast.destructive(title: Text(title), description: Text(message))
        : ShadToast(title: Text(title), description: Text(message));
    ShadToaster.of(context).show(toast);
  }

  bool _isDuplicate(String code, {String? exceptId}) => _promos.any(
    (p) => p.id != exceptId && p.code.toLowerCase() == code.toLowerCase(),
  );
  Future<void> _add() async {
    final result = await showPromoFormSheet(context, isDuplicate: _isDuplicate);
    if (result == null || !mounted) return;

    try {
      await _repo.insert(result);
    } on DuplicateCodeException {
      _toast('Gagal', 'Kode ${result.code} sudah ada', error: true);
      return;
    }

    await _load();
    if (mounted) _toast('Berhasil', 'Promo ${result.code} ditambahkan');
  }

  Future<void> _edit(Promo promo) async {
    final result = await showPromoFormSheet(
      context,
      initial: promo,
      isDuplicate: (code) => _isDuplicate(code, exceptId: promo.id),
      onDelete: () => _delete(promo),
    );
    if (result == null || !mounted) return;

    try {
      await _repo.update(result);
    } on DuplicateCodeException {
      _toast('Gagal', 'Kode ${result.code} sudah ada', error: true);
      return;
    }

    await _load();
    if (mounted) _toast('Berhasil', 'Promo ${result.code} diperbarui');
  }

  Future<bool> _delete(Promo promo) async {
    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: const Text('Hapus promo?'),
        description: Text(
          '${promo.code} akan dihapus. Riwayat transaksi yang memakainya tidak berubah.',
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

    await _repo.delete(promo.id);
    await _load();
    if (mounted) _toast('Berhasil', '${promo.code} berhasil dihapus');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Diskon & Promo',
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
          : _promos.isEmpty
          ? Center(
              child: Text(
                'Belum ada promo.\nTekan Tambah untuk membuat.',
                textAlign: TextAlign.center,
                style: AppTypography.getText(
                  size: 14,
                  color: colors.mutedForeground,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _promos.length,
              separatorBuilder: (_, _) => AppSpacing.sm,
              itemBuilder: (context, index) => _card(_promos[index]),
            ),
    );
  }

  Widget _card(Promo promo) {
    final colors = ShadTheme.of(context).colorScheme;

    return Opacity(
      opacity: promo.isActive ? 1 : 0.5,
      child: Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              padding: EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  promo.label,
                  textAlign: TextAlign.center,
                  style: AppTypography.getText(
                    size: 13,
                    weight: AppTypography.bold,
                    color: colors.primary,
                  ),
                ),
              ),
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
                          promo.code,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.getText(
                            size: 15,
                            weight: AppTypography.semibold,
                            color: colors.foreground,
                          ),
                        ),
                      ),
                      if (!promo.isActive) ...[
                        AppSpacing.smH,
                        const ShadBadge.secondary(child: Text('Nonaktif')),
                      ],
                    ],
                  ),
                  if (promo.summary.isNotEmpty) ...[
                    AppSpacing.xs,
                    Text(
                      promo.summary,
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
              onPressed: () => _edit(promo),
            ),
          ],
        ),
      ),
    );
  }
}
