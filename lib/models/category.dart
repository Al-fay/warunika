import 'package:material_ui/material_ui.dart';

enum CategoryTone { primary, secondary, tertiary }

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.tone,
    this.productCount = 0,
  });

  final int id;
  final String name;
  final IconData icon;
  final CategoryTone tone;
  final int productCount;
}
