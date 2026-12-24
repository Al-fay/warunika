import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/models/dashboard_data.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/report_export.dart';

abstract final class ReportPdf {
  static const maxTransactions = 500;

  static String t(String input) {
    final out = StringBuffer();
    for (final r in input.runes) {
      if (r == 0x2013 || r == 0x2014) {
        out.write('-'); // tanda hubung panjang dari formatRange
      } else if ((r >= 32 && r <= 126) || (r >= 160 && r <= 255)) {
        out.writeCharCode(r);
      } else if (r < 32 || r == 127) {
        out.write(' '); // karakter kontrol dan baris baru
      } else {
        out.write('?');
      }
    }
    return out.toString();
  }

  static pw.TextStyle _s(
    double size, {
    bool bold = false,
    PdfColor color = PdfColors.grey900,
  }) => pw.TextStyle(
    fontSize: size,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    color: color,
  );

  static pw.Widget _heading(String text, PdfColor accent) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
    child: pw.Text(text, style: _s(12, bold: true, color: accent)),
  );

  static pw.Widget _note(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 4),
    child: pw.Text(t(text), style: _s(8, color: PdfColors.grey600)),
  );

  static pw.Widget _table({
    required List<String> headers,
    required List<List<String>> rows,
    required PdfColor accent,
    required Set<int> rightAligned,
    Map<int, pw.TableColumnWidth>? widths,
  }) {
    final aligns = {
      for (var i = 0; i < headers.length; i++)
        i: rightAligned.contains(i)
            ? pw.Alignment.centerRight
            : pw.Alignment.centerLeft,
    };

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: [
        for (final r in rows) [for (final c in r) t(c)],
      ],
      headerStyle: _s(9, bold: true, color: PdfColors.white),
      headerDecoration: pw.BoxDecoration(color: accent),
      cellStyle: _s(9),
      headerAlignments: aligns,
      cellAlignments: aligns,
      columnWidths: widths,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
      ),
    );
  }

  static pw.Widget _title(ReportExportData d, PdfColor accent) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(t(d.store.name), style: _s(20, bold: true)),
        if (d.store.address.isNotEmpty)
          pw.Text(t(d.store.address), style: _s(9, color: PdfColors.grey600)),
        if (d.store.phone.isNotEmpty)
          pw.Text(
            'Telp ${t(d.store.phone)}',
            style: _s(9, color: PdfColors.grey600),
          ),
        pw.SizedBox(height: 12),
        pw.Text('Laporan Penjualan', style: _s(14, bold: true, color: accent)),
        pw.Text(t(d.periodText), style: _s(11)),
        pw.Text(
          'Dibuat ${formatDateTime(d.generatedAt)}',
          style: _s(8, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 6),
        pw.Divider(color: accent, thickness: 1.2),
      ],
    );
  }

  static pw.Widget _barRow(BarPoint x, int max, PdfColor accent) {
    // Dua bagian Expanded harus sama-sama minimal 1, jadi totalnya 101
    final int fill = x.value == 0
        ? 1
        : (x.value * 100 / max).round().clamp(1, 100).toInt();

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        children: [
          pw.SizedBox(width: 120, child: pw.Text(t(x.tooltip), style: _s(8))),
          pw.Expanded(
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: fill,
                  child: pw.Container(
                    height: 8,
                    color: x.value == 0 ? PdfColors.grey300 : accent,
                  ),
                ),
                pw.Expanded(flex: 101 - fill, child: pw.SizedBox()),
              ],
            ),
          ),
          pw.SizedBox(
            width: 80,
            child: pw.Text(
              rupiah(x.value),
              style: _s(8),
              textAlign: pw.TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  static Future<Uint8List> build(ReportExportData d) async {
    final accent = PdfColor.fromInt(d.accent);
    final b = d.dashboard;
    final p = d.period;

    final voided = d.sales.where((s) => s.isVoid).length;
    final change = b.revenueChange;
    final changeText = change == null
        ? (b.revenue > 0 ? 'Belum ada pembanding' : '-')
        : '${change >= 0 ? '+' : '-'}${change.abs()}% dari ${p.compareLabel}';

    // Perjam: jam tanpa penjualan tidak ditampilkan. Selain itu semua periode
    final bars = p.hourly ? b.bars.where((x) => x.value > 0).toList() : b.bars;
    final barMax = bars.fold<int>(0, (m, x) => x.value > m ? x.value : m);

    final shown = d.sales.take(maxTransactions).toList();
    final paySum = b.payments.fold<int>(0, (s, x) => s + x.total);

    final doc = pw.Document(
      title: t('Laporan Penjualan ${d.store.name}'),
      author: t(d.store.name),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        maxPages:
            200, // bawaannya 20 halaman, terlalu sedikit untuk laporan panjang
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              t('Laporan Penjualan | ${d.periodText}'),
              style: _s(8, color: PdfColors.grey600),
            ),
            pw.Text(
              'Halaman ${ctx.pageNumber} dari ${ctx.pagesCount}',
              style: _s(8, color: PdfColors.grey600),
            ),
          ],
        ),
        build: (ctx) => [
          _title(d, accent),
          _heading('Ringkasan', accent),
          _table(
            headers: ['Keterangan', 'Nilai'],
            rows: [
              ['Total penjualan (omzet)', rupiah(b.revenue)],
              ['Perubahan', changeText],
              ['Jumlah transaksi', formatThousands(b.count)],
              ['Item terjual', formatThousands(b.items)],
              ['Rata-rata per transaksi', rupiah(b.average)],
              [
                'Laba kotor',
                b.knownSales == 0
                    ? '-'
                    : '${rupiah(b.profit)}${b.margin == null ? '' : ' (margin ${b.margin}%)'}',
              ],
            ],
            accent: accent,
            rightAligned: {1},
          ),
          _note(
            'Transaksi yang dibatalkan tidak dihitung dalam angka di atas'
            '${voided > 0 ? ' ($voided transaksi dibatalkan).' : '.'}',
          ),
          _note(
            'Laba kotor = penjualan setelah diskon (tanpa pajak dan biaya '
            'layanan) dikurangi harga modal.'
            '${b.unknownSales > 0 ? ' ${b.unknownSales} transaksi tanpa harga modal tidak dihitung.' : ''}',
          ),

          _heading('Penjualan ${p.unit}', accent),
          if (barMax == 0)
            _note('Belum ada penjualan pada periode ini.')
          else ...[
            for (final x in bars) _barRow(x, barMax, accent),
          ],

          if (b.payments.isNotEmpty) ...[
            _heading('Metode pembayaran', accent),
            _table(
              headers: ['Metode', 'Transaksi', 'Total', '%'],
              rows: [
                for (final x in b.payments)
                  [
                    x.name,
                    formatThousands(x.count),
                    rupiah(x.total),
                    paySum == 0 ? '0%' : '${(x.total * 100 / paySum).round()}%',
                  ],
              ],
              accent: accent,
              rightAligned: {1, 2, 3},
            ),
          ],

          if (b.topProducts.isNotEmpty) ...[
            _heading('Produk terlaris', accent),
            _table(
              headers: ['No', 'Produk', 'Terjual', 'Nilai penjualan'],
              rows: [
                for (var i = 0; i < b.topProducts.length; i++)
                  [
                    '${i + 1}',
                    b.topProducts[i].name,
                    formatThousands(b.topProducts[i].qty),
                    rupiah(b.topProducts[i].revenue),
                  ],
              ],
              accent: accent,
              rightAligned: {0, 2, 3},
              widths: {
                0: const pw.FixedColumnWidth(30),
                1: const pw.FlexColumnWidth(3),
                2: const pw.FixedColumnWidth(60),
                3: const pw.FixedColumnWidth(100),
              },
            ),
          ],

          if (b.lowStock.isNotEmpty) ...[
            _heading('Stok menipis', accent),
            _table(
              headers: ['Produk', 'Stok'],
              rows: [
                for (final x in b.lowStock)
                  [x.name, x.stock == 0 ? 'Habis' : '${x.stock}'],
              ],
              accent: accent,
              rightAligned: {1},
            ),
            if (b.lowStockCount > b.lowStock.length)
              _note(
                'dan ${b.lowStockCount - b.lowStock.length} produk lainnya.',
              ),
          ],

          _heading('Daftar transaksi', accent),
          if (shown.isEmpty)
            _note('Belum ada transaksi pada periode ini.')
          else
            _table(
              headers: ['Waktu', 'No.', 'Metode', 'Total', 'Status'],
              rows: [
                for (final s in shown)
                  [
                    formatDateTime(s.createdAt),
                    s.shortId,
                    s.paymentMethod,
                    rupiah(s.total),
                    s.isVoid ? 'Dibatalkan' : 'Selesai',
                  ],
              ],
              accent: accent,
              rightAligned: {3},
            ),
          if (d.sales.length > shown.length)
            _note(
              'Menampilkan ${shown.length} dari ${d.sales.length} transaksi '
              'terbaru. Daftar lengkap tersedia di laporan Excel.',
            ),
        ],
      ),
    );

    return doc.save();
  }
}
