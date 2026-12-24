import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/report_export.dart';

// Karakter kontrol tidak sah di dalam file xlsx dan merusak seluruh berkas.
// Nama produk dari input pengguna jadi harus dibersihkan dulu
String _x(String s) => s.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ');

String _two(int n) => n.toString().padLeft(2, '0');
String _isoDate(DateTime t) => '${t.year}-${_two(t.month)}-${_two(t.day)}';

class _Rows {
  _Rows(this.sheet);

  final Sheet sheet;
  int _r = 0;

  static final _bold = CellStyle(bold: true);
  static final _money = CellStyle(numberFormat: NumFormat.standard_3); // #,##0

  /// Angka (int) ditulis sebagai angka, supaya bisa dijumlahkan di Excel.
  /// Teks ditulis sebagai teks, jadi isi yang diawali '=' tidak dijalankan
  /// sebagai rumus
  void add(
    List<Object?> values, {
    Set<int> money = const {},
    bool bold = false,
  }) {
    for (var c = 0; c < values.length; c++) {
      final v = values[c];
      final CellValue? cell = switch (v) {
        null => null,
        int n => IntCellValue(n),
        _ => TextCellValue(_x('$v')),
      };
      if (cell == null) continue;

      sheet.updateCell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: _r),
        cell,
        cellStyle: bold
            ? _bold
            : (v is int && money.contains(c) ? _money : null),
      );
    }
    _r++;
  }

  void blank() => _r++;

  void widths(List<double> w) {
    for (var i = 0; i < w.length; i++) {
      sheet.setColumnWidth(i, w[i]);
    }
  }
}

abstract final class ReportXlsx {
  static Uint8List build(ReportExportData d) {
    final book = Excel.createExcel();
    book.rename('Sheet1', 'Ringkasan');

    _summary(_Rows(book['Ringkasan']), d);
    _transactions(_Rows(book['Transaksi']), d);
    _items(_Rows(book['Item']), d);

    final bytes = book.encode();
    if (bytes == null) throw StateError('Gagal membuat file Excel');
    return Uint8List.fromList(bytes);
  }

  static void _summary(_Rows w, ReportExportData d) {
    final b = d.dashboard;
    final p = d.period;
    final change = b.revenueChange;

    w
      ..add([d.store.name], bold: true)
      ..add(['Laporan Penjualan'], bold: true)
      ..add(['Periode', d.periodText])
      ..add(['Dibuat', formatDateTime(d.generatedAt)])
      ..blank()
      ..add(['Ringkasan'], bold: true)
      ..add(['Total penjualan (omzet)', b.revenue], money: {1})
      ..add([
        'Perubahan dari ${p.compareLabel}',
        change == null
            ? 'Belum ada pembanding'
            : '${change >= 0 ? '+' : '-'}${change.abs()}%',
      ])
      ..add(['Jumlah transaksi', b.count])
      ..add(['Item terjual', b.items])
      ..add(['Rata-rata per transaksi', b.average], money: {1})
      ..add(['Laba kotor', b.knownSales == 0 ? '-' : b.profit], money: {1})
      ..add(['Margin', b.margin == null ? '-' : '${b.margin}%'])
      ..add([
        'Catatan',
        'Omzet dan jumlah hanya memuat transaksi selesai. Transaksi dibatalkan '
            'ada di sheet Transaksi dengan status Dibatalkan.',
      ])
      ..blank()
      ..add(['Per metode pembayaran'], bold: true)
      ..add(['Metode', 'Transaksi', 'Total'], bold: true);
    for (final x in b.payments) {
      w.add([x.name, x.count, x.total], money: {2});
    }

    w
      ..blank()
      ..add(['Produk terlaris'], bold: true)
      ..add(['No', 'Produk', 'Terjual', 'Nilai penjualan'], bold: true);
    for (var i = 0; i < b.topProducts.length; i++) {
      final x = b.topProducts[i];
      w.add([i + 1, x.name, x.qty, x.revenue], money: {3});
    }

    w
      ..blank()
      ..add(['Penjualan ${p.unit}'], bold: true)
      ..add(['Periode', 'Total'], bold: true);
    for (final x in b.bars) {
      w.add([x.tooltip, x.value], money: {1});
    }

    if (b.lowStock.isNotEmpty) {
      w
        ..blank()
        ..add(['Stok menipis'], bold: true)
        ..add(['Produk', 'Stok'], bold: true);
      for (final x in b.lowStock) {
        w.add([x.name, x.stock]);
      }
    }

    w.widths([34, 22, 18, 20]);
  }

  static void _transactions(_Rows w, ReportExportData d) {
    w.add([
      'No. Transaksi',
      'Tanggal',
      'Jam',
      'Metode',
      'Subtotal',
      'Diskon',
      'Biaya Layanan',
      'Pajak',
      'Total',
      'Dibayar',
      'Kembalian',
      'Status',
    ], bold: true);

    for (final s in d.sales) {
      w.add(
        [
          s.shortId,
          _isoDate(s.createdAt),
          formatTime(s.createdAt),
          s.paymentMethod,
          s.subtotal,
          s.discount,
          s.service,
          s.tax,
          s.total,
          s.paid,
          s.change,
          s.isVoid ? 'Dibatalkan' : 'Selesai',
        ],
        money: {4, 5, 6, 7, 8, 9, 10},
      );
    }
    w.widths([16, 12, 8, 18, 14, 12, 14, 12, 14, 14, 14, 12]);
  }

  static void _items(_Rows w, ReportExportData d) {
    w.add([
      'No. Transaksi',
      'Tanggal',
      'Produk',
      'Varian',
      'Jumlah',
      'Harga Satuan',
      'Total',
      'Status',
    ], bold: true);

    for (final s in d.sales) {
      for (final i in s.items) {
        w.add(
          [
            s.shortId,
            _isoDate(s.createdAt),
            i.productName,
            i.options.join(', '),
            i.qty,
            i.unitPrice,
            i.total,
            s.isVoid ? 'Dibatalkan' : 'Selesai',
          ],
          money: {5, 6},
        );
      }
    }
    w.widths([16, 12, 30, 28, 8, 14, 14, 12]);
  }
}
