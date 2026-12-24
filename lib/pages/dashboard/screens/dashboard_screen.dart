import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/demo_data.dart';
import 'package:warunika/core/database/report_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/core/widgets/global_app_bar.dart';
import 'package:warunika/models/dashboard_data.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/dashboard/widgets/sales_bar_chart.dart';
import 'package:warunika/pages/dashboard/widgets/export_sheet.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repo = ReportRepository();
  DashboardRange _range = DashboardRange.today;
  DashboardData? _data;
  bool _loading = true;
  int _loadSeq = 0;
  DateTimeRange? _custom;

  ReportPeriod get _period => _custom != null
      ? ReportPeriod.custom(_custom!.start, _custom!.end)
      : ReportPeriod.present(_range, DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
    DataEvents.sales.addListener(_load);
    DataEvents.catalog.addListener(_load);
  }

  @override
  void dispose() {
    DataEvents.sales.removeListener(_load);
    DataEvents.catalog.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    try {
      final data = await _repo.load(_period);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      setState(() => _loading = false);
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Terjadi kesalahan'),
          description: const Text('Gagal memuat dashboard'),
        ),
      );
    }
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: today,
      initialDateRange: _custom ?? DateTimeRange(start: today, end: today),
      helpText: 'Pilih tanggal atau rentang',
      saveText: 'Terapkan',
    );
    if (picked == null || !mounted) return;

    if (picked.end.difference(picked.start).inDays > 365) {
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Rentang terlalu panjang'),
          description: const Text('Maksimal 1 tahun'),
        ),
      );
      return;
    }

    setState(() => _custom = picked);
    _load();
  }

  Future<void> _openExport() async {
    final data = _data;
    if (data == null) return;

    await showExportSheet(
      context,
      period: data.period,
      hasSales: data.count > 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GlobalAppBar(title: 'Dashboard', showLogo: true),
      body: Column(
        children: [
          _rangeChips(),
          Expanded(
            child: _loading && _data == null
                ? Center(child: CircularProgressIndicator())
                : RefreshIndicator(onRefresh: _load, child: _content()),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    final data = _data;
    final colors = ShadTheme.of(context).colorScheme;

    if (data == null) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Center(
            child: Text(
              'Data belum bisa ditampilkan.\nTarik layar untuk mencoba lagi.',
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

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        _hero(data),
        AppSpacing.sm,
        ShadButton.outline(
          height: 44,
          leading: const Icon(LucideIcons.download, size: 18),
          onPressed: _openExport,
          child: const Text('Ekspor laporan (PDF / Excel)'),
        ),
        AppSpacing.sm,
        Row(
          spacing: 8,
          children: [
            Expanded(child: _stat('Transaksi', formatThousands(data.count))),
            Expanded(child: _stat('Item terjual', formatThousands(data.items))),
            Expanded(child: _stat('Rata-rata', rupiah(data.average))),
          ],
        ),
        AppSpacing.md,
        _profitCard(data),
        AppSpacing.md,
        _card(
          'Penjualan ${data.period.unit}',
          data.revenue == 0
              ? _empty('Belum ada penjualan pada periode ini')
              : SalesBarChart(points: data.bars),
        ),
        AppSpacing.md,
        _card('Produk terlaris', _topProducts(data)),
        AppSpacing.md,
        _card('Metode pembayaran', _payments(data)),
        AppSpacing.md,
        _card(
          data.lowStockCount > 0
              ? 'Stok menipis (${data.lowStockCount})'
              : 'Stok menipis',
          _lowStock(data),
        ),
        if (kDebugMode) ...[AppSpacing.md, _debugTools()],
      ],
    );
  }

  Widget _rangeChips() {
    final colors = ShadTheme.of(context).colorScheme;
    final presets = DashboardRange.values;

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: presets.length + 1,
        separatorBuilder: (_, _) => AppSpacing.smH,
        itemBuilder: (context, index) {
          final isCustom = index == presets.length;
          final selected = isCustom
              ? _custom != null
              : (_custom == null && presets[index] == _range);
          final label = isCustom
              ? (_custom == null ? 'Pilih tanggal' : _period.label)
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

  Widget _hero(DashboardData d) {
    final colors = ShadTheme.of(context).colorScheme;
    final on = colors.primaryForeground;
    final change = d.revenueChange;

    final note = change == null
        ? (d.revenue > 0 ? 'Belum ada pembanding' : 'Belum ada penjualan')
        : '${change >= 0 ? '>' : '▼'} ${change.abs()}% dari ${d.period.compareLabel}';

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Omzet ${d.period.title}',
            style: AppTypography.getText(
              size: 13,
              color: on.withValues(alpha: 0.85),
            ),
          ),
          AppSpacing.xs,
          Text(
            rupiah(d.revenue),
            style: AppTypography.getText(
              size: 28,
              weight: AppTypography.bold,
              color: on,
            ),
          ),
          AppSpacing.xs,
          Text(
            note,
            style: AppTypography.getText(
              size: 13,
              color: on.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    final colors = ShadTheme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.getText(
              size: 12,
              color: colors.mutedForeground,
            ),
          ),
          AppSpacing.xs,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTypography.getText(
                size: 16,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(String text) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.getText(size: 13, color: colors.mutedForeground),
      ),
    );
  }

  Widget _card(String title, Widget child) {
    final colors = ShadTheme.of(context).colorScheme;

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
          Text(
            title,
            style: AppTypography.getText(
              size: 15,
              weight: AppTypography.bold,
              color: colors.foreground,
            ),
          ),
          AppSpacing.md,
          child,
        ],
      ),
    );
  }

  Widget _topProducts(DashboardData d) {
    final colors = ShadTheme.of(context).colorScheme;
    if (d.topProducts.isEmpty) return _empty('Belum ada produk terjual');

    return Column(
      children: [
        for (var i = 0; i < d.topProducts.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: colors.primary.withValues(alpha: 0.1),
                  child: Text(
                    '${i + 1}',
                    style: AppTypography.getText(
                      size: 12,
                      weight: AppTypography.bold,
                      color: colors.primary,
                    ),
                  ),
                ),
                AppSpacing.mdH,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.topProducts[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.getText(
                          size: 14,
                          weight: AppTypography.semibold,
                          color: colors.foreground,
                        ),
                      ),
                      Text(
                        '${formatThousands(d.topProducts[i].qty)} terjual',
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
                  rupiah(d.topProducts[i].revenue),
                  style: AppTypography.getText(
                    size: 13,
                    weight: AppTypography.semibold,
                    color: colors.foreground,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _payments(DashboardData d) {
    final colors = ShadTheme.of(context).colorScheme;
    if (d.payments.isEmpty) return _empty('Belum ada pembayaran');

    final sum = d.payments.fold<int>(0, (s, p) => s + p.total);

    return Column(
      children: [
        for (final p in d.payments)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${p.name} (${p.count}x)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.getText(
                          size: 13,
                          color: colors.foreground,
                        ),
                      ),
                    ),
                    Text(
                      rupiah(p.total),
                      style: AppTypography.getText(
                        size: 13,
                        weight: AppTypography.semibold,
                        color: colors.foreground,
                      ),
                    ),
                  ],
                ),
                AppSpacing.xs,
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: sum == 0 ? 0 : p.total / sum,
                    minHeight: 6,
                    color: colors.primary,
                    backgroundColor: colors.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _lowStock(DashboardData d) {
    final colors = ShadTheme.of(context).colorScheme;
    if (d.lowStock.isEmpty) return _empty('Semua stok aman');

    return Column(
      children: [
        for (final item in d.lowStock)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.getText(
                      size: 14,
                      color: colors.foreground,
                    ),
                  ),
                ),
                AppSpacing.smH,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (item.stock == 0 ? colors.destructive : colors.primary)
                            .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.stock == 0 ? 'Habis' : 'Sisa ${item.stock}',
                    style: AppTypography.getText(
                      size: 11,
                      weight: AppTypography.semibold,
                      color: item.stock == 0
                          ? colors.destructive
                          : colors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (d.lowStockCount > d.lowStock.length)
          _empty('dan ${d.lowStockCount - d.lowStock.length} produk lainnya'),
      ],
    );
  }

  Widget _debugTools() {
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: ShadButton.outline(
            onPressed: () async {
              final n = await DemoData.seed();
              if (!mounted) return;
              ShadToaster.of(context).show(
                ShadToast(
                  title: const Text('Data contoh'),
                  description: Text(
                    n == 0 ? 'Buat produk dulu' : '$n transaksi dibuat',
                  ),
                ),
              );
            },
            child: const Text('Debug: isi data'),
          ),
        ),
        Expanded(
          child: ShadButton.outline(
            onPressed: DemoData.clear,
            child: const Text('Debug: hapus data'),
          ),
        ),
      ],
    );
  }

  Widget _profitCard(DashboardData d) {
    final colors = ShadTheme.of(context).colorScheme;

    final notes = [
      if (d.unknownSales > 0)
        '${d.unknownSales} transaksi belum punya modal, tidak dihitung',
      if (d.productsWithoutCost > 0)
        '${d.productsWithoutCost} produk aktif belum diisi harga modal',
    ];

    return _card(
      'Laba kotor',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (d.knownSales == 0)
            _empty(
              d.count == 0
                  ? 'Belum ada penjualan pada periode ini'
                  : 'Isi harga modal produk untuk melihat laba',
            )
          else ...[
            Text(
              rupiah(d.profit),
              style: AppTypography.getText(
                size: 24,
                weight: AppTypography.bold,
                color: d.profit < 0 ? colors.destructive : colors.foreground,
              ),
            ),
            if (d.margin != null)
              Text(
                'Margin ${d.margin}% dari ${rupiah(d.profitNet)} penjualan bersih',
                style: AppTypography.getText(
                  size: 12,
                  color: colors.mutedForeground,
                ),
              ),
          ],
          for (final note in notes) ...[
            AppSpacing.xs,
            Text(
              note,
              style: AppTypography.getText(size: 12, color: colors.primary),
            ),
          ],
        ],
      ),
    );
  }
}
