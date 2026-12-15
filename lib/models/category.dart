import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/utils/category_icons.dart';

enum CategoryTone { primary, secondary, tertiary }

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.tone,
    this.productCount = 0,
  });

  final String id;
  final String name;
  final String iconKey;
  final CategoryTone tone;
  final int productCount;

  IconData get icon => categoryIcons[iconKey] ?? LucideIcons.package;

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      iconKey: map['icon'] as String,
      tone:
          CategoryTone.values.asNameMap()[map['tone']] ?? CategoryTone.primary,
      productCount: (map['product_count'] as int?) ?? 0,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'icon': iconKey,
    'tone': tone.name,
  };
}
