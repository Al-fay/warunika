import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/export/report_exporter.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/dashboard_data.dart';
import 'package:warunika/models/report_export.dart';

Future<void> showExportSheet(
  BuildContext context, {
  required ReportPeriod period,
  required bool hasSales,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _ExportSheet(period: period, hasSales: hasSales),
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.period, required this.hasSales});

  final ReportPeriod period;
  final bool hasSales;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  ReportFormat? _busy; // format yang sedang dibuat
  String? _error;

  Future<void> _run(ReportFormat format) async {
    setState(() {
      _busy = format;
      _error = null;
    });

    try {
      final exporter = ReportExporter();

      // Buat file PDF atau Excel.
      final file = await exporter.export(widget.period, format);

      if (!mounted) return;

      // Tampilkan dialog penyimpanan perangkat.
      final savedPath = await exporter.saveToDevice(file);

      if (!mounted) return;

      // Pengguna membatalkan dialog penyimpanan.
      if (savedPath == null) {
        setState(() => _busy = null);
        return;
      }

      ShadToaster.of(context).show(
        ShadToast(
          title: const Text('Berhasil disimpan'),
          description: Text(
            'File ${file.uri.pathSegments.last} berhasil disimpan.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _busy = null;
        _error = 'Gagal menyimpan laporan. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ekspor Laporan',
            style: AppTypography.getText(
              size: 18,
              weight: AppTypography.bold,
              color: colors.foreground,
            ),
          ),
          AppSpacing.xs,
          Text(
            widget.period.label,
            style: AppTypography.getText(
              size: 13,
              color: colors.mutedForeground,
            ),
          ),
          if (!widget.hasSales) ...[
            AppSpacing.sm,
            Text(
              'Belum ada penjualan pada periode ini. Laporan tetap bisa dibuat.',
              style: AppTypography.getText(size: 12, color: colors.primary),
            ),
          ],
          AppSpacing.md,
          _option(
            format: ReportFormat.pdf,
            icon: LucideIcons.fileText,
            title: 'PDF',
            subtitle: 'Siap dibaca dan dicetak: ringkasan, grafik, dan daftar transaksi',
          ),
          AppSpacing.sm,
          _option(
            format: ReportFormat.xlsx,
            icon: LucideIcons.fileSpreadsheet,
            title: 'Excel (.xlsx)',
            subtitle:
                'Untuk diolah: ringkasan, semua transaksi, dan rincian item',
          ),
          if (_error != null) ...[
            AppSpacing.sm,
            Text(
              _error!,
              style: AppTypography.getText(size: 12, color: colors.destructive),
            ),
          ],
        ],
      ),
    );
  }

  Widget _option({
    required ReportFormat format,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final colors = ShadTheme.of(context).colorScheme;
    final working = _busy == format;
    final disabled = _busy != null;

    return Opacity(
      opacity: disabled && !working ? 0.5 : 1,
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: working ? colors.primary : colors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: disabled ? null : () => _run(format),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: working
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(icon, color: colors.primary),
                ),
                AppSpacing.mdH,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        working ? 'Membuat $title...' : title,
                        style: AppTypography.getText(
                          size: 14,
                          weight: AppTypography.semibold,
                          color: colors.foreground,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: AppTypography.getText(
                          size: 12,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
