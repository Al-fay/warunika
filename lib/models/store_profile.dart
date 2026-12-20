class StoreProfile {
  const StoreProfile({
    this.name = 'Nama Toko',
    this.address = '',
    this.phone = '',
    this.email = '',
  });

  final String name;
  final String address;
  final String phone;
  final String email;

  static const _kName = 'store.name';
  static const _kAddress = 'store.address';
  static const _kPhone = 'store.phone';
  static const _kEmail = 'store.email';

  static const _oldName = 'receipt.shop';
  static const _oldAddress = 'receipt.address';

  static final _phonePattern = RegExp(r'^[0-9+\-() ]{6,20}$');
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String _read(String? raw, int max) {
    final t = (raw ?? '').trim();
    return t.length > max ? t.substring(0, max) : t;
  }

  factory StoreProfile.fromMap(Map<String, String> map) {
    const d = StoreProfile();
    // ?? hanya jatuh ke data lama kalau kuncinya belum ada sama sekali
    final name = _read(map[_kName] ?? map[_oldName], 32);

    return StoreProfile(
      name: name.isEmpty ? d.name : name,
      address: _read(map[_kAddress] ?? map[_oldAddress], 64),
      phone: _read(map[_kPhone], 20),
      email: _read(map[_kEmail], 60),
    );
  }

  Map<String, String> toMap() => {
    _kName: name.trim(),
    _kAddress: address.trim(),
    _kPhone: phone.trim(),
    _kEmail: email.trim(),
  };

  String? validate() {
    final n = name.trim();
    if (n.isEmpty) return 'Nama toko wajib diisi';
    if (n.length > 32) return 'Nama toko maksimal 32 karakter';
    if (address.trim().length > 64) return 'Alamat maksimal 64 karakter';

    final p = phone.trim();
    if (p.isNotEmpty && !_phonePattern.hasMatch(p)) {
      return 'Nomor telepon tidak valid';
    }

    final e = email.trim();
    if (e.isNotEmpty && (e.length > 60 || !_emailPattern.hasMatch(e))) {
      return 'Format email tidak valid';
    }
    return null;
  }
}
