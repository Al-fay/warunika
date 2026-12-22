import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/models/store_profile.dart';

abstract final class ShareText {
  static String _clean(String s) =>
      s.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ').trim();

  static String sale(Sale s, StoreProfile store, {String footer = ''}) {
    final b = StringBuffer()..writeln('*${_clean(store.name)}*');
    if (store.address.isNotEmpty) b.writeln(_clean(store.address));
    if (store.phone.isNotEmpty) b.writeln('Telp ${_clean(store.phone)}');

    b
      ..writeln()
      ..writeln('Nota ${s.shortId}')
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
}
