import 'package:warunika/core/printing/receipt_builder.dart';

abstract final class EscPos {
  static List<int> encode(
    List<ReceiptLine> lines, {
    bool cut = false,
    int feed = 4,
  }) {
    final out = <int>[0x1B, 0x40]; // ESC @ : reset printer

    for (final line in lines) {
      final align = switch (line.align) {
        ReceiptAlign.left => 0,
        ReceiptAlign.center => 1,
        ReceiptAlign.right => 2,
      };

      out
        ..addAll([0x1B, 0x61, align]) // ESC a n : perataan
        ..addAll([0x1B, 0x45, line.bold ? 1 : 0]) // ESC E n : tebal
        ..addAll([0x1D, 0x21, line.large ? 0x11 : 0x00]) // GS ! n : ukuran
        // Pagar kedua: hanya ASCII 32-126 yang boleh sampai ke printer
        ..addAll(line.text.codeUnits.map((c) => c >= 32 && c <= 126 ? c : 63))
        ..add(0x0A); // baris baru
    }

    out
      ..addAll([0x1B, 0x61, 0]) // kembalikan ke normal
      ..addAll([0x1B, 0x45, 0])
      ..addAll([0x1D, 0x21, 0x00])
      ..addAll([0x1B, 0x64, feed]); // ESC d n : dorong kertas n baris
    if (cut) out.addAll([0x1D, 0x56, 0x42, 0x00]); // GS V : potong kertas

    return out;
  }
}
