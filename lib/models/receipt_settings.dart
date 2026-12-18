class ReceiptSettings {
  const ReceiptSettings({
    this.shopName = 'Nama Toko',
    this.address = '',
    this.footer = 'Terima kasih atas kunjungan Anda',
    this.paperMm = 58,
    this.autoPrint = false,
    this.printerMac,
    this.printerName,
  });

  final String shopName;
  final String address;
  final String footer;
  final int paperMm; // 58 atau 80
  final bool autoPrint;
  final String? printerMac;
  final String? printerName;

  int get chars => paperMm == 80 ? 48 : 32;
  bool get hasPrinter => printerMac != null;

  static const _kShop = 'receipt.shop';
  static const _kAddress = 'receipt.address';
  static const _kFooter = 'receipt.footer';
  static const _kPaper = 'receipt.paper';
  static const _kAuto = 'receipt.auto';
  static const _kMac = 'printer.mac';
  static const _kName = 'printer.name';

  static final _macPattern = RegExp(r'^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$');

  static String _read(String? raw, String fallback, int max) {
    if (raw == null) return fallback;
    final t = raw.trim();
    return t.length > max ? t.substring(0, max) : t;
  }

  factory ReceiptSettings.fromMap(Map<String, String> map) {
    const d = ReceiptSettings();
    final shop = _read(map[_kShop], d.shopName, 32);
    final mac = (map[_kMac] ?? '').trim();
    final name = _read(map[_kName], '', 60);
    final validMac = _macPattern.hasMatch(mac);

    return ReceiptSettings(
      shopName: shop.isEmpty ? d.shopName : shop,
      address: _read(map[_kAddress], d.address, 64),
      footer: _read(map[_kFooter], d.footer, 64),
      paperMm: int.tryParse(map[_kPaper] ?? '') == 80 ? 80 : 58,
      autoPrint: map[_kAuto] == '1',
      printerMac: validMac ? mac : null,
      printerName: validMac && name.isNotEmpty ? name : null,
    );
  }

  Map<String, String> toMap() => {
    _kShop: shopName.trim(),
    _kAddress: address.trim(),
    _kFooter: footer.trim(),
    _kPaper: '$paperMm',
    _kAuto: autoPrint ? '1' : '0',
    _kMac: printerMac ?? '',
    _kName: printerName ?? '',
  };

  String? validate() {
    if (shopName.trim().isEmpty) return 'Nama toko wajib diisi';
    if (shopName.trim().length > 32) return 'Nama toko maksimal 32 karakter';
    if (address.length > 64) return 'Alamat maksimal 64 karakter';
    if (footer.length > 64) return 'Catatan bawah maksimal 64 karakter';
    if (paperMm != 58 && paperMm != 80) return 'Ukuran kertas tidak valid';
    final mac = printerMac;
    if (mac != null && !_macPattern.hasMatch(mac)) {
      return 'Alamat printer tidak valid';
    }
    return null;
  }
}
