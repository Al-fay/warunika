import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_colors.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/product/widgets/product_image.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, required this.onEdit});

  final Product product;
  final VoidCallback onEdit;

  bool get _lowStock => product.stock <= 5;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final stockColor = _lowStock ? colors.destructive : colors.tertiary;

    return Opacity(
      opacity: product.isActive ? 1 : 0.5,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            _thumbnail(colors),
            AppSpacing.mdH,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.getText(
                            size: 15,
                            weight: AppTypography.semibold,
                            color: colors.foreground,
                          ),
                        ),
                      ),
                      if (!product.isActive) ...[
                        AppSpacing.smH,
                        ShadBadge(child: Text('Nonaktif')),
                      ],
                    ],
                  ),
                  Text(
                    product.category,
                    style: AppTypography.getText(
                      size: 12,
                      color: colors.mutedForeground,
                    ),
                  ),
                  AppSpacing.xs,
                  Row(
                    children: [
                      Text(
                        rupiah(product.price),
                        style: AppTypography.getText(
                          size: 14,
                          weight: AppTypography.bold,
                          color: colors.primary,
                        ),
                      ),
                      AppSpacing.smH,
                      // Lencana stok
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: stockColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Stok ${product.stock}',
                          style: AppTypography.getText(
                            size: 11,
                            weight: AppTypography.semibold,
                            color: stockColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AppSpacing.smH,
            ShadIconButton.outline(
              icon: const Icon(LucideIcons.pencil, size: 18),
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbnail(ShadColorScheme colors) {
    return ClipRRect(
      borderRadius: BorderRadiusGeometry.circular(12),
      child: SizedBox.square(
        dimension: 56,
        child: ProductImage(fileName: product.imageUrl, cacheWidth: 200),
      ),
    );
  }
}
