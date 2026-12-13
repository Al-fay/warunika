import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/models/product.dart';

class CartBar extends StatelessWidget {
  const CartBar({
    super.key,
    required this.itemCount,
    required this.total,
    required this.onDetail,
    required this.onCheckout,
  });

  final int itemCount;
  final int total;
  final VoidCallback onDetail;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final text = TextStyle(color: colors.primaryForeground);

    final bar = SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          color: colors.primary,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onDetail,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                spacing: 12,
                children: [
                  Icon(
                    LucideIcons.shoppingBag,
                    color: colors.primaryForeground,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'PESANAN AKTIF • KETUK UNTUK DETAIL',
                          style: text.copyWith(fontSize: 11),
                        ),
                        Text(
                          '$itemCount Item • ${rupiah(total)}',
                          style: text.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: onCheckout,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primaryForeground,
                      foregroundColor: colors.primary,
                      minimumSize: const Size(0, 44),
                    ),
                    icon: const Icon(LucideIcons.arrowRight, size: 18),
                    iconAlignment: IconAlignment.end,
                    label: const Text('Checkout'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: itemCount > 0 ? bar : const SizedBox(width: double.infinity),
    );
  }
}
