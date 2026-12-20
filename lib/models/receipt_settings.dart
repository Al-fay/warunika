class ReceiptSettings {
  const ReceiptSettings({
    this.footer = 'Terima kasih atas kunjungan Anda',
    this.paperMm = 58,
    this.autoPrint = false,
    this.printerMac,
    this.printerName,
    this.columns,
  });

  final String footer;
  final int paperMm; // 58 atau 80
  final bool autoPrint;
  final String? printerMac;
  final String? printerName;
  final int? columns;

  int get chars => columns ?? (paperMm == 80 ? 48 : 32);
  bool get hasPrinter => printerMac != null;

  static const _kFooter = 'receipt.footer';
  static const _kPaper = 'receipt.paper';
  static const _kAuto = 'receipt.auto';
  static const _kMac = 'printer.mac';
  static const _kName = 'printer.name';
  static const _kCols = 'receipt.cols';

  static final _macPattern = RegExp(r'^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$');

  static String _read(String? raw, String fallback, int max) {
    if (raw == null) return fallback;
    final t = raw.trim();
    return t.length > max ? t.substring(0, max) : t;
  }

  factory ReceiptSettings.fromMap(Map<String, String> map) {
    const d = ReceiptSettings();
    final mac = (map[_kMac] ?? '').trim();
    final name = _read(map[_kName], '', 60);
    final validMac = _macPattern.hasMatch(mac);
    final cols = int.tryParse(map[_kCols] ?? '');

    return ReceiptSettings(
      footer: _read(map[_kFooter], d.footer, 64),
      paperMm: int.tryParse(map[_kPaper] ?? '') == 80 ? 80 : 58,
      autoPrint: map[_kAuto] == '1',
      printerMac: validMac ? mac : null,
      printerName: validMac && name.isNotEmpty ? name : null,
      columns: (cols != null && cols >= 20 && cols <= 64) ? cols : null,
    );
  }

  Map<String, String> toMap() => {
    _kFooter: footer.trim(),
    _kPaper: '$paperMm',
    _kAuto: autoPrint ? '1' : '0',
    _kMac: printerMac ?? '',
    _kName: printerName ?? '',
    _kCols: columns == null ? '' : '$columns',
  };

  String? validate() {
    if (footer.length > 64) return 'Catatan bawah maksimal 64 karakter';
    if (paperMm != 58 && paperMm != 80) return 'Ukuran kertas tidak valid';
    final c = columns;
    if (c != null && (c < 20 || c > 64)) return 'Lebar cetak 20-64 karakter';
    final mac = printerMac;
    if (mac != null && !_macPattern.hasMatch(mac)) {
      return 'Alamat printer tidak valid';
    }
    return null;
  }
}
