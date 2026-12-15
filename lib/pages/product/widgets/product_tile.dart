import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_colors.dart';
import 'package:warunika/models/product.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, required this.onEdit});

  final Product product;
  final VoidCallback onEdit;

  bool get _lowStock => product.stock <= 5;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final stockColor = _lowStock ? colors.destructive : colors.tertiary;

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(children: [
          
        ],
      ),
    );
  }

  Widget _thumbnail(ShadColorScheme colors) {
    final placeholder = ColoredBox(
      color: colors.muted,
      child: Icon(LucideIcons.package, color: colors.mutedForeground),
    );

    return ClipRRect(
      borderRadius: BorderRadiusGeometry.circular(12),
      child: SizedBox.square(
        dimension: 56,
        child: product.imageUrl == null
            ? placeholder
            : Image.network(
                product.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
