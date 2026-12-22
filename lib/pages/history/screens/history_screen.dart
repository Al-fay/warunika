import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/sale_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/core/widgets/global_app_bar.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/pages/history/widgets/sale_card.dart';
import 'package:warunika/pages/history/widgets/sale_detail_sheet.dart';
import 'package:warunika/core/printing/printer_service.dart';
import 'package:warunika/core/printing/receipt_service.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/share/share_text.dart';
import 'package:warunika/pages/history/widgets/whatsapp_sheet.dart';

enum HistoryRange {
  today('Hari ini'),
  yesterday('Kemarin'),
  week('7 hari'),
  month('30 hari');

  const HistoryRange(this.label);
  final String label;

  (DateTime, DateTime) bounds(DateTime now) {
    final t = startOfDay(now);
    final tomorrow = DateTime(t.year, t.month, t.day + 1);

    return switch (this) {
      HistoryRange.today => (t, tomorrow),
      HistoryRange.yesterday => (DateTime(t.year, t.month, t.day - 1), t),
      HistoryRange.week => (DateTime(t.year, t.month, t.day - 6), tomorrow),
      HistoryRange.month => (DateTime(t.year, t.month, t.day - 29), tomorrow),
    };
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repo = SaleRepository();
  final _receipt = ReceiptService();
  HistoryRange _range = HistoryRange.today;
  List<Sale> _sales = [];
  bool _loading = true;
  int _loadSeq = 0;
  final _settingsRepo = SettingsRepository();
  DateTimeRange? _custom;

  (DateTime, DateTime) get _bounds {
    final c = _custom;
    if (c != null) {
      return (
        DateTime(c.start.year, c.start.month, c.start.day),
        DateTime(c.end.year, c.end.month, c.end.day + 1),
      );
    }
    return _range.bounds(DateTime.now());
  }

  String get _rangeLabel {
    final c = _custom;
    return c == null ? _range.label : formatRange(c.start, c.end);
  }

  String get _periodText {
    final (from, to) = _bounds;
    return formatRange(from, to.subtract(const Duration(days: 1)));
  }

  @override
  void initState() {
    super.initState();
    _load();
    DataEvents.sales.addListener(_load);
  }

  @override
  void dispose() {
    DataEvents.sales.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    final (from, to) = _bounds;

    try {
      final list = await _repo.getByRange(from, to);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _sales = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      setState(() => _loading = false);
      _toast('Terjadi kesalahan', 'Gagal memuat riwayat', error: true);
    }
  }

  void _toast(String title, String message, {bool error = false}) {
    final toast = error
        ? ShadToast.destructive(title: Text(title), description: Text(message))
        : ShadToast(title: Text(title), description: Text(message));
    ShadToaster.of(context).show(toast);
  }

  Future<void> _printSale(Sale sale) async {
    try {
      await _receipt.printSale(sale);
      if (mounted) _toast('Struk dicetak', sale.shortId);
    } on PrintException catch (e) {
      if (mounted) _toast('Gagal mencetak', e.message, error: true);
    } catch (_) {
      if (mounted) {
        _toast('Gagal mencetak', 'Terjadi kesalahan pada printer', error: true);
      }
    }
  }

  Future<void> _openDetail(Sale sale) {
    return showSaleDetailSheet(
      context,
      sale: sale,
      onPrint: () => _printSale(sale),
      onShare: () => _shareSale(sale),
      onVoid: sale.isVoid ? null : () => _void(sale),
    );
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = startOfDay(now);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: today,
      initialDateRange: _custom ?? DateTimeRange(start: today, end: today),
      helpText: 'Pilih tanggal atau rentang',
      saveText: 'Terapkan',
    );
    if (picked == null || !mounted) return;

    if (picked.end.difference(picked.start).inDays > 92) {
      _toast(
        'Rentang terlalu panjang',
        'Maksimal sekitar 3 bulan',
        error: true,
      );
      return;
    }

    setState(() => _custom = picked);
    _load();
  }

  Future<bool> _void(Sale sale) async {
    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: const Text('Batalkan transaksi?'),
        description: Text(
          '${sale.shortId} senilai ${rupiah(sale.total)} akan dibatalkan dan '
          'stok produk dikembalikan. Tindakan ini tidak bisa diurungkan.',
        ),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;

    try {
      final lost = await _repo.voidSale(sale.id);
      if (!mounted) return true;

      _toast(
        'Transaksi dibatalkan',
        lost == 0
            ? 'Stok produk sudah dikembalikan'
            : 'Stok dikembalikan, kecuali $lost item yang produknya sudah dihapus',
      );
      return true;
    } on CheckoutException catch (e) {
      if (mounted) _toast('Tidak bisa dibatalkan', e.message, error: true);
      return false;
    } catch (_) {
      if (mounted) {
        _toast('Terjadi kesalahan', 'Gagal membatalkan transaksi', error: true);
      }
      return false;
    }
  }

  Future<void> _shareSale(Sale sale) async {
    try {
      final store = await _settingsRepo.getStoreProfile();
      final receipt = await _settingsRepo.getReceiptSettings();
      if (!mounted) return;

      await showWhatsAppSheet(
        context,
        title: 'Kirim struk ${sale.shortId}',
        message: ShareText.sale(sale, store, footer: receipt.footer),
      );
    } catch (_) {
      if (mounted) {
        _toast('Terjadi kesalahan', 'Gagal menyiapkan pesan', error: true);
      }
    }
  }

  Future<void> _shareReport() async {
    try {
      final store = await _settingsRepo.getStoreProfile();
      if (!mounted) return;

      await showWhatsAppSheet(
        context,
        title: 'Kirim laporan',
        message: ShareText.report(
          sales: _sales,
          store: store,
          period: _periodText,
        ),
      );
    } catch (_) {
      if (mounted) {
        _toast('Terjadi kesalahan', 'Gagal menyiapkan laporan', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GlobalAppBar(title: 'Riwayat', showLogo: true),
      body: Column(
        children: [
          _rangeChips(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(onRefresh: _load, child: _content()),
          ),
        ],
      ),
    );
  }

  Widget _rangeChips() {
    final colors = ShadTheme.of(context).colorScheme;
    final presets = HistoryRange.values;

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: presets.length + 1, // +1 untuk chip Pilih tanggal
        separatorBuilder: (_, _) => AppSpacing.smH,
        itemBuilder: (context, index) {
          final isCustom = index == presets.length;
          final selected = isCustom
              ? _custom != null
              : (_custom == null && presets[index] == _range);
          final label = isCustom
              ? (_custom == null
                    ? 'Pilih tanggal'
                    : formatRange(_custom!.start, _custom!.end))
              : presets[index].label;
          final fg = selected ? colors.primaryForeground : colors.foreground;

          return ChoiceChip(
            avatar: isCustom
                ? Icon(LucideIcons.calendar, size: 16, color: fg)
                : null,
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            selectedColor: colors.primary,
            backgroundColor: colors.card,
            side: BorderSide(color: selected ? colors.primary : colors.border),
            labelStyle: TextStyle(color: fg),
            onSelected: (_) {
              if (isCustom) {
                _pickDates();
                return;
              }
              setState(() {
                _range = presets[index];
                _custom = null; // kembali ke pilihan cepat
              });
              _load();
            },
          );
        },
      ),
    );
  }

  Widget _content() {
    final colors = ShadTheme.of(context).colorScheme;

    if (_sales.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Center(
            child: Text(
              'Belum ada transaksi\n$_rangeLabel',
              textAlign: TextAlign.center,
              style: AppTypography.getText(
                size: 14,
                color: colors.mutedForeground,
              ),
            ),
          ),
        ],
      );
    }

    final completed = _sales.where((s) => !s.isVoid).toList();
    final revenue = completed.fold<int>(0, (sum, s) => sum + s.total);
    final voidCount = _sales.length - completed.length;

    // Total per hari dan susunan baris: penanda tanggal lalu transaksinya
    final dayTotals = <DateTime, int>{};
    final rows = <Object>[];
    DateTime? currentDay;

    for (final s in _sales) {
      final day = startOfDay(s.createdAt);
      if (currentDay != day) {
        currentDay = day;
        rows.add(day);
      }
      if (!s.isVoid) dayTotals[day] = (dayTotals[day] ?? 0) + s.total;
      rows.add(s);
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: rows.length + 1,
      separatorBuilder: (_, index) => AppSpacing.sm,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _summaryCard(revenue, completed.length, voidCount);
        }

        final row = rows[index - 1];

        return switch (row) {
          final DateTime day => _dayHeader(day, dayTotals[day] ?? 0),
          final Sale sale => SaleCard(
            sale: sale,
            onTap: () => _openDetail(sale),
          ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }

  Widget _summaryCard(int revenue, int count, int voidCount) {
    final colors = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Penjualan • $_rangeLabel',
            style: AppTypography.getText(
              size: 13,
              color: colors.primaryForeground.withValues(alpha: 0.85),
            ),
          ),
          AppSpacing.xs,
          Text(
            rupiah(revenue),
            style: AppTypography.getText(
              size: 26,
              weight: AppTypography.bold,
              color: colors.primaryForeground,
            ),
          ),
          AppSpacing.sm,
          OutlinedButton.icon(
            onPressed: _shareReport,
            icon: const Icon(LucideIcons.send, size: 16),
            label: const Text('Kirim laporan via WhatsApp'),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.primaryForeground,
              side: BorderSide(
                color: colors.primaryForeground.withValues(alpha: 0.6),
              ),
              minimumSize: const Size.fromHeight(44),
            ),
          ),
          AppSpacing.xs,
          Text(
            voidCount == 0
                ? '$count transaksi'
                : '$count transaksi • $voidCount dibatalkan',
            style: AppTypography.getText(
              size: 13,
              color: colors.primaryForeground.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayHeader(DateTime day, int total) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            formatDay(day),
            style: AppTypography.getText(
              size: 13,
              weight: AppTypography.semibold,
              color: colors.mutedForeground,
            ),
          ),
          Text(
            rupiah(total),
            style: AppTypography.getText(
              size: 13,
              weight: AppTypography.semibold,
              color: colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}
