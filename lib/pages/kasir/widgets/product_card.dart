import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/models/product.dart';

import 'quantity_stepper.dart';
import 'square_icon_button.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.qty,
    required this.isGrid,
    required this.onOptions,
    required this.onPlus,
    required this.onMinus,
  });

  final Product product;
  final int qty;
  final bool isGrid;
  final VoidCallback onOptions;
  final VoidCallback onPlus;
  final VoidCallback onMinus;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = qty > 0;

    final options = SquareIconButton(
      icon: LucideIcons.slidersHorizontal,
      label: 'Atur pesanan',
      onTap: product.stock > 0 ? onOptions : null,
    );

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          product.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Text(
          rupiah(product.price),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: selected ? colors.primary : colors.foreground,
          ),
        ),
      ],
    );

    final actions = Row(
      mainAxisAlignment: MainAxisAlignment.end,
      spacing: 6,
      children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: selected
                ? QuantityStepper(
                    key: const ValueKey('stepper'),
                    qty: qty,
                    onMinus: onMinus,
                    onPlus: qty < product.stock ? onPlus : null,
                  )
                : const SizedBox(height: 44, width: double.infinity),
          ),
        ),
        options,
      ],
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: selected
            ? Color.alphaBlend(
                colors.primary.withValues(alpha: 0.06),
                colors.card,
              )
            : colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? colors.primary : colors.border),
      ),
      child: isGrid
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _image(context)),
                Padding(padding: const EdgeInsets.all(10), child: info),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: actions,
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 100, child: _image(context)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [info, actions],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _image(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.muted,
      child: Icon(LucideIcons.coffee, color: colors.mutedForeground, size: 32),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (product.imageUrl case final url?)
          Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          )
        else
          placeholder,
        Positioned(
          top: 6,
          left: 6,
          child: _tag('STOK: ${product.stock}', colors.card, colors.foreground),
        ),
        if (qty > 0)
          Positioned(
            top: 6,
            right: 6,
            child: _tag('${qty}x', colors.primary, colors.primaryForeground),
          ),
      ],
    );
  }

  Widget _tag(String text, Color background, Color foreground) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
    );
  }
}
