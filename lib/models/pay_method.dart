import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/utils/payment_icons.dart';

class PayMethod {
  const PayMethod({
    required this.id,
    required this.name,
    required this.iconKey,
    this.isCash = false,
    this.note = '',
    this.isActive = true,
  });

  final String id;
  final String name;
  final String iconKey;
  final bool isCash;
  final String note;
  final bool isActive;

  IconData get icon => paymentIcons[iconKey] ?? LucideIcons.wallet;

  PayMethod copyWith({
    String? name,
    String? iconKey,
    bool? isCash,
    String? note,
    bool? isActive,
  }) {
    return PayMethod(
      id: id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      isCash: isCash ?? this.isCash,
      note: note ?? this.note,
      isActive: isActive ?? this.isActive,
    );
  }

  String? validate() {
    final n = name.trim();
    if (n.isEmpty) return 'Nama metode wajib diisi';
    if (n.length > 30) return 'Nama metode maksimal 30 karakter';
    if (note.length > 100) return 'Catatan maksimal 100 karakter';
    return null;
  }

  factory PayMethod.fromMap(Map<String, Object?> map) {
    return PayMethod(
      id: map['id'] as String,
      name: map['name'] as String,
      iconKey: map['icon'] as String,
      isCash: (map['is_cash'] as int) == 1,
      note: map['note'] as String,
      isActive: (map['is_active'] as int) == 1,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name.trim(),
    'icon': iconKey,
    'is_cash': isCash ? 1 : 0,
    'note': note.trim(),
    'is_active': isActive ? 1 : 0,
  };
}
