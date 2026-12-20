import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/models/receipt_settings.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/models/store_profile.dart';

enum ReceiptAlign { left, center, right }

class ReceiptLine {
  const ReceiptLine(
    this.text, {
    this.align = ReceiptAlign.left,
    this.bold = false,
    this.large = false,
  });

  final String text;
  final ReceiptAlign align;
  final bool bold;
  final bool large;
}

abstract final class ReceiptBuilder {
  static String ascii(String input) {
    final out = StringBuffer();
    for (final rune in input.runes) {
      if (rune == 9 || rune == 10 || rune == 13) {
        out.writeCharCode(32);
      } else if (rune >= 32 && rune <= 126) {
        out.writeCharCode(rune);
      } else {
        out.writeCharCode(63);
      }
    }
    return out.toString();
  }

  /// Memecah teks per kata supaya tiap baris muat dalam [width]
  static List<String> wrap(String text, int width) {
    final lines = <String>[];
    var current = '';

    for (final word in ascii(text).split(' ')) {
      if (word.isEmpty) continue;
      var w = word;

      // Satu kata lebih panjang dari baris: dipotong paksa
      while (w.length > width) {
        if (current.isNotEmpty) {
          lines.add(current);
          current = '';
        }
        lines.add(w.substring(0, width));
        w = w.substring(width);
      }

      if (current.isEmpty) {
        current = w;
      } else if (current.length + 1 + w.length <= width) {
        current = '$current $w';
      } else {
        lines.add(current);
        current = w;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines;
  }

  /// Kiri dan kanan dalam satu baris, dipisah spasi
  static String row(String left, String right, int width) {
    final l = ascii(left);
    final r = ascii(right);
    final room = width - r.length - 1;
    final shown = room <= 0 ? '' : (l.length > room ? l.substring(0, room) : l);
    final gap = width - shown.length - r.length;
    return '$shown${' ' * (gap < 1 ? 1 : gap)}$r';
  }

  static List<ReceiptLine> build(
    Sale sale,
    ReceiptSettings s,
    StoreProfile store,
  ) {
    final w = s.chars;
    final lines = <ReceiptLine>[];
    String n(int v) => formatThousands(v);

    void rule() => lines.add(ReceiptLine('-' * w));

    void addCenter(String t, {bool bold = false, bool large = false}) {
      // Huruf besar memakan dua kolom per karakter
      for (final l in wrap(t, large ? w ~/ 2 : w)) {
        lines.add(
          ReceiptLine(l, align: ReceiptAlign.center, bold: bold, large: large),
        );
      }
    }

    void addWrapped(String t, {int indent = 0, bool bold = false}) {
      for (final l in wrap(t, w - indent)) {
        lines.add(ReceiptLine('${' ' * indent}$l', bold: bold));
      }
    }

    void addRow(String left, String right, {bool bold = false}) {
      lines.add(ReceiptLine(row(left, right, w), bold: bold));
    }

    addCenter(store.name, bold: true, large: true);
    if (store.address.isNotEmpty) addCenter(store.address);
    if (store.phone.isNotEmpty) addCenter('Telp ${store.phone}');
    rule();
    addRow(sale.shortId, formatDateTime(sale.createdAt));
    if (sale.isVoid) addCenter('*** DIBATALKAN ***', bold: true);
    rule();

    for (final item in sale.items) {
      addWrapped(item.productName, bold: true);
      if (item.options.isNotEmpty) {
        addWrapped(item.options.join(', '), indent: 2);
      }
      addRow('  ${item.qty} x ${n(item.unitPrice)}', n(item.total));
    }

    rule();
    addRow('Subtotal', n(sale.subtotal));
    if (sale.discount > 0) {
      final label = sale.discountLabel == null
          ? 'Diskon'
          : 'Diskon (${sale.discountLabel})';
      addRow(label, '-${n(sale.discount)}');
    }
    if (sale.service > 0) {
      addRow(sale.serviceLabel ?? 'Biaya layanan', n(sale.service));
    }

    if (sale.tax > 0) addRow(sale.taxLabel ?? 'Pajak', n(sale.tax));

    rule();
    addRow('TOTAL', 'Rp ${n(sale.total)}', bold: true);
    addWrapped('Metode: ${sale.paymentMethod}');
    if (sale.paid != sale.total) {
      addRow('Dibayar', n(sale.paid));
      addRow('Kembali', n(sale.change));
    }

    rule();
    if (s.footer.isNotEmpty) addCenter(s.footer);
    return lines;
  }

  /// Teks polos untuk pratinjau di layar, meniru perataan di kertas
  static String toPlainText(List<ReceiptLine> lines, int width) {
    return lines
        .map((l) {
          final len = l.large ? l.text.length * 2 : l.text.length;
          final free = width > len ? width - len : 0;
          return switch (l.align) {
            ReceiptAlign.left => l.text,
            ReceiptAlign.center => '${' ' * (free ~/ 2)}${l.text}',
            ReceiptAlign.right => '${' ' * free}${l.text}',
          };
        })
        .join('\n');
  }

  /// Baris dengan panjang berbeda-beda, masing-masing berakhir '|'.
  /// Baris terpanjang yang '|'-nya masih utuh = lebar printer
  static List<ReceiptLine> calibration(int paperMm) {
    final sizes = paperMm == 80
        ? [40, 42, 44, 46, 48, 50, 52]
        : [28, 29, 30, 31, 32, 33, 34, 36];

    return [
      const ReceiptLine(
        'KALIBRASI LEBAR',
        align: ReceiptAlign.center,
        bold: true,
      ),
      const ReceiptLine('Cari baris terpanjang'),
      const ReceiptLine('yang tanda | di ujung'),
      const ReceiptLine('kanannya masih utuh.'),
      const ReceiptLine('Angka di awal baris itu'),
      const ReceiptLine('adalah lebar printer.'),
      for (final n in sizes) ReceiptLine('${'$n>'.padRight(n - 1, '=')}|'),
    ];
  }
}
