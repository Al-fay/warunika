import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/models/store_profile.dart';

abstract final class ShareText {
  // Karakter kontrol dibuang supaya satu nama produk tidak merusak susunan pesan
  static String _clean(String s) =>
      s.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ').trim();

  static String sale(Sale s, StoreProfile store, {String footer = ''}) {
    final b = StringBuffer()..writeln('*${_clean(store.name)}*');
    if (store.address.isNotEmpty) b.writeln(_clean(store.address));
    if (store.phone.isNotEmpty) b.writeln('Telp ${_clean(store.phone)}');

    b
      ..writeln()
      ..writeln('Struk ${s.shortId}')
      ..writeln(formatDateTime(s.createdAt));
    if (s.isVoid) b.writeln('*TRANSAKSI DIBATALKAN*');
    b.writeln();

    for (final i in s.items) {
      b.writeln('${i.qty}x ${_clean(i.productName)} — ${rupiah(i.total)}');
      if (i.options.isNotEmpty) b.writeln('_${_clean(i.options.join(', '))}_');
    }

    b
      ..writeln()
      ..writeln('Subtotal: ${rupiah(s.subtotal)}');
    if (s.discount > 0) {
      final label = s.discountLabel == null
          ? 'Diskon'
          : 'Diskon (${_clean(s.discountLabel!)})';
      b.writeln('$label: -${rupiah(s.discount)}');
    }
    if (s.service > 0) {
      b.writeln(
        '${_clean(s.serviceLabel ?? 'Biaya layanan')}: ${rupiah(s.service)}',
      );
    }
    if (s.tax > 0) {
      b.writeln('${_clean(s.taxLabel ?? 'Pajak')}: ${rupiah(s.tax)}');
    }
    b
      ..writeln('*Total: ${rupiah(s.total)}*')
      ..writeln('Metode: ${_clean(s.paymentMethod)}');
    if (s.paid != s.total) {
      b
        ..writeln('Dibayar: ${rupiah(s.paid)}')
        ..writeln('Kembalian: ${rupiah(s.change)}');
    }
    if (footer.isNotEmpty) {
      b
        ..writeln()
        ..writeln(_clean(footer));
    }
    return b.toString().trimRight();
  }

  static String report({
    required List<Sale> sales,
    required StoreProfile store,
    required String period,
    int maxChars = 2000, // batas panjang bagian rincian
  }) {
    final done = sales.where((s) => !s.isVoid).toList();
    final voided = sales.length - done.length;
    final revenue = done.fold<int>(0, (a, s) => a + s.total);
    final items = done.fold<int>(
      0,
      (a, s) => a + s.items.fold<int>(0, (b, i) => b + i.qty),
    );
    final average = done.isEmpty ? 0 : revenue ~/ done.length;

    final byMethod = <String, ({int count, int total})>{};
    for (final s in done) {
      final cur = byMethod[s.paymentMethod];
      byMethod[s.paymentMethod] = (
        count: (cur?.count ?? 0) + 1,
        total: (cur?.total ?? 0) + s.total,
      );
    }
    final methods = byMethod.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));

    final head = StringBuffer()
      ..writeln('*Laporan Penjualan*')
      ..writeln('*${_clean(store.name)}*')
      ..writeln(period)
      ..writeln()
      ..writeln('Total penjualan: *${rupiah(revenue)}*')
      ..writeln(
        'Transaksi: ${done.length}${voided > 0 ? ' ($voided dibatalkan)' : ''}',
      )
      ..writeln('Item terjual: $items')
      ..writeln('Rata-rata per transaksi: ${rupiah(average)}');

    if (methods.isNotEmpty) {
      head
        ..writeln()
        ..writeln('*Per metode pembayaran*');
      for (final m in methods) {
        head.writeln(
          '• ${_clean(m.key)} (${m.value.count}x): ${rupiah(m.value.total)}',
        );
      }
    }

    // Total per hari, hanya transaksi yang selesai
    final dayTotals = <DateTime, int>{};
    for (final s in done) {
      final d = startOfDay(s.createdAt);
      dayTotals[d] = (dayTotals[d] ?? 0) + s.total;
    }

    // (teks, apakah baris transaksi). Penanda tanggal bukan transaksi
    final entries = <(String, bool)>[];
    DateTime? current;
    for (final s in sales) {
      final day = startOfDay(s.createdAt);
      if (day != current) {
        current = day;
        entries.add((
          '\n*${formatDay(day)}* — ${rupiah(dayTotals[day] ?? 0)}',
          false,
        ));
      }
      final tag = s.isVoid ? ' (dibatalkan)' : '';
      entries.add((
        '${formatTime(s.createdAt)} ${s.shortId} • '
            '${_clean(s.paymentMethod)} • ${rupiah(s.total)}$tag',
        true,
      ));
    }

    final out = StringBuffer(head.toString())
      ..writeln()
      ..writeln('*Rincian transaksi*');
    final start = out.length;
    final totalTx = entries.where((e) => e.$2).length;
    var shown = 0;

    for (var i = 0; i < entries.length; i++) {
      final (line, isTx) = entries[i];
      // Penanda tanggal hanya ditulis kalau transaksi di bawahnya ikut muat
      final need =
          line.length +
          (!isTx && i + 1 < entries.length ? entries[i + 1].$1.length : 0);
      if (out.length - start + need > maxChars) break;

      out.writeln(line);
      if (isTx) shown++;
    }

    if (shown < totalTx) {
      out
        ..writeln()
        ..writeln(
          '… dan ${totalTx - shown} transaksi lainnya (lihat di aplikasi)',
        );
    }
    return out.toString().trimRight();
  }
}
