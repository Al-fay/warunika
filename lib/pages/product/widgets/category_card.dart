import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_colors.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/category.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.category, required this.onEdit});

  final Category category;
  final VoidCallback onEdit;

  Color _toneColor(ShadColorScheme colors) => switch (category.tone) {
    CategoryTone.primary => colors.primary,
    CategoryTone.secondary => colors.secondary,
    CategoryTone.tertiary => colors.tertiary,
  };

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final tone = _toneColor(colors);

    return Opacity(
      opacity: category.isActive ? 1 : 0.55,
      child: Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tone.withValues(alpha: 0.25)),
              ),
              child: Icon(category.icon, color: tone),
            ),
            AppSpacing.mdH,
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.getText(
                            size: 16,
                            weight: AppTypography.semibold,
                            color: colors.foreground,
                          ),
                        ),
                      ),
                      if (!category.isActive) ...[
                        AppSpacing.smH,
                        const ShadBadge.secondary(child: Text('Nonaktif')),
                      ],
                    ],
                  ),
                  AppSpacing.xs,
                  Text(
                    '${category.productCount} produk terdaftar',
                    style: AppTypography.getText(
                      size: 13,
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.smH,
            ShadIconButton.outline(
              icon: Icon(LucideIcons.pencil, size: 18),
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}
