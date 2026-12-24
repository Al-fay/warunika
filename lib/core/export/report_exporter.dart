import 'dart:io';
import 'dart:isolate';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:warunika/core/database/report_repository.dart';
import 'package:warunika/core/database/sale_repository.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/export/report_pdf.dart';
import 'package:warunika/core/export/report_xlsx.dart';
import 'package:warunika/core/theme/app_colors.dart';
import 'package:warunika/models/dashboard_data.dart';
import 'package:warunika/models/report_export.dart';

class ReportExporter {
  static const _prefix = 'laporan-penjualan_';

  final _reports = ReportRepository();
  final _sales = SaleRepository();
  final _settings = SettingsRepository();

  static String _stamp(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  Future<File> export(ReportPeriod period, ReportFormat format) async {
    final dashboard = await _reports.load(period);
    final sales = await _sales.getByRange(period.from, period.to);
    final store = await _settings.getStoreProfile();

    final data = ReportExportData(
      store: store,
      dashboard: dashboard,
      sales: sales,
      generatedAt: DateTime.now(),
      accent: AppColors.primary.toARGB32(),
    );

    final bytes = switch (format) {
      ReportFormat.pdf => await Isolate.run(() => ReportPdf.build(data)),
      ReportFormat.xlsx => await Isolate.run(() => ReportXlsx.build(data)),
    };

    final dir = await getTemporaryDirectory();
    await _cleanOld(dir);

    final last = DateTime(period.to.year, period.to.month, period.to.day - 1);

    final ext = format == ReportFormat.pdf ? 'pdf' : 'xlsx';

    final filename = '$_prefix${_stamp(period.from)}_${_stamp(last)}.$ext';

    final file = File('${dir.path}/$filename');

    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  /// Membuka dialog penyimpanan perangkat.
  /// Pengguna dapat memilih folder Downloads.
  Future<String?> saveToDevice(File file) async {
    final filename = file.uri.pathSegments.last;

    return FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        sourceFilePath: file.path,
        fileName: filename,
      ),
    );
  }

  Future<void> _cleanOld(Directory dir) async {
    final limit = DateTime.now().subtract(const Duration(days: 1));

    try {
      await for (final e in dir.list()) {
        if (e is! File || !e.uri.pathSegments.last.startsWith(_prefix)) {
          continue;
        }

        if ((await e.lastModified()).isBefore(limit)) {
          await e.delete();
        }
      }
    } catch (_) {
      // Kegagalan pembersihan tidak menggagalkan ekspor.
    }
  }
}
