class PriceBreakdown {
  const PriceBreakdown({
    required this.subtotal,
    required this.discount,
    required this.service,
    required this.tax,
    required this.total,
    required this.serviceLabel,
    required this.taxLabel,
  });

  final int subtotal;
  final int discount;
  final int service;
  final int tax;
  final int total;
  final String serviceLabel;
  final String taxLabel;
}

class TaxSettings {
  const TaxSettings({
    this.taxEnabled = true,
    this.taxName = 'PB1',
    this.taxPercent = 10,
    this.serviceEnabled = false,
    this.servicePercent = 0,
  });

  final bool taxEnabled;
  final String taxName;
  final int taxPercent;
  final bool serviceEnabled;
  final int servicePercent;

  static const _kTaxEnabled = 'tax.enabled';
  static const _kTaxName = 'tax.name';
  static const _kTaxPercent = 'tax.percent';
  static const _kServiceEnabled = 'service.enabled';
  static const _kServicePercent = 'service.percent';

  TaxSettings copyWith({
    bool? taxEnabled,
    String? taxName,
    int? taxPercent,
    bool? serviceEnabled,
    int? servicePercent,
  }) {
    return TaxSettings(
      taxEnabled: taxEnabled ?? this.taxEnabled,
      taxName: taxName ?? this.taxName,
      taxPercent: taxPercent ?? this.taxPercent,
      serviceEnabled: serviceEnabled ?? this.serviceEnabled,
      servicePercent: servicePercent ?? this.servicePercent,
    );
  }

  static int _percentOf(int base, int percent) => (base * percent + 50) ~/ 100;

  PriceBreakdown calculate({required int subtotal, int discount = 0}) {
    final afterDiscount = subtotal - discount;
    final base = afterDiscount < 0 ? 0 : afterDiscount;

    final service = serviceEnabled ? _percentOf(base, servicePercent) : 0;
    final tax = taxEnabled ? _percentOf(base + service, taxPercent) : 0;

    return PriceBreakdown(
      subtotal: subtotal,
      discount: discount,
      service: service,
      tax: tax,
      total: base + service + tax,
      serviceLabel: 'Biaya layanan $servicePercent%',
      taxLabel: '$taxName $taxPercent%',
    );
  }

  String get summary {
    final tax = taxEnabled ? '$taxName $taxPercent%' : 'Pajak nonaktif';
    final service = serviceEnabled ? 'Layanan $servicePercent%' : 'Layanan 0%';
    return '$tax · $service';
  }

  String? validate() {
    final name = taxName.trim();
    if (name.isEmpty || name.length > 20) {
      return 'Nama pajak 1-20 karakter';
    }
    if (taxPercent < 0 || taxPercent > 100) return 'Persen pajak 0-100';
    if (servicePercent < 0 || servicePercent > 100) {
      return 'Persen biaya layanan 0-100';
    }
    return null;
  }

  static bool _readBool(String? raw, bool fallback) =>
      raw == null ? fallback : raw == '1';

  static int _readPercent(String? raw, int fallback) {
    final n = int.tryParse(raw ?? '');
    return (n == null || n < 0 || n > 100) ? fallback : n;
  }

  factory TaxSettings.fromMap(Map<String, String> map) {
    const d = TaxSettings(); // nilai bawaan
    final name = (map[_kTaxName] ?? '').trim();

    return TaxSettings(
      taxEnabled: _readBool(map[_kTaxEnabled], d.taxEnabled),
      taxName: name.isEmpty || name.length > 20 ? d.taxName : name,
      taxPercent: _readPercent(map[_kTaxPercent], d.taxPercent),
      serviceEnabled: _readBool(map[_kServiceEnabled], d.serviceEnabled),
      servicePercent: _readPercent(map[_kServicePercent], d.servicePercent),
    );
  }

  Map<String, String> toMap() => {
    _kTaxEnabled: taxEnabled ? '1' : '0',
    _kTaxName: taxName.trim(),
    _kTaxPercent: '$taxPercent',
    _kServiceEnabled: serviceEnabled ? '1' : '0',
    _kServicePercent: '$servicePercent',
  };
}
