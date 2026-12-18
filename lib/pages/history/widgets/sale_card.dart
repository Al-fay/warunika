import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/sale.dart';

class SaleCard extends StatelessWidget {
  const SaleCard({super.key, required this.sale, required this.onTap});

  final Sale sale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final summary = sale.items
        .map((i) => '${i.qty}x ${i.productName}')
        .join(', ');

    return Opacity(
      opacity: sale.isVoid ? 0.6 : 1,
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadiusGeometry.circular(16),
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(LucideIcons.receiptText, color: colors.primary),
                ),
                AppSpacing.mdH,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${formatTime(sale.createdAt)} • ${sale.paymentMethod}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.getText(
                                size: 14,
                                weight: AppTypography.semibold,
                                color: colors.foreground,
                              ),
                            ),
                          ),
                          if (sale.isVoid) ...[
                            AppSpacing.smH,
                            const ShadBadge.destructive(
                              child: Text('Dibatalkan'),
                            ),
                          ],
                        ],
                      ),
                      AppSpacing.xs,
                      Text(
                        summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.getText(
                          size: 12,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.smH,
                Text(
                  rupiah(sale.total),
                  style:
                      AppTypography.getText(
                        size: 14,
                        weight: AppTypography.bold,
                        color: colors.foreground,
                      ).copyWith(
                        decoration: sale.isVoid
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
