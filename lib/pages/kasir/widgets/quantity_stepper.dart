import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'square_icon_button.dart';

import 'package:warunika/core/theme/app_typography.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.qty,
    required this.onMinus,
    required this.onPlus,
  });

  final int qty;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SquareIconButton(
          icon: LucideIcons.minus,
          label: 'Kurangi',
          onTap: onMinus,
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            ),
            child: Text(
              '$qty',
              key: ValueKey(qty),
              maxLines: 1,
              textAlign: TextAlign.center,
              style: AppTypography.getText(
                size: 15,
                weight: AppTypography.semibold,
                color: ShadTheme.of(context).colorScheme.foreground,
              ),
            ),
          ),
        ),
        SquareIconButton(
          icon: LucideIcons.plus,
          label: 'Tambah jumlah',
          onTap: onPlus,
          filled: true,
        ),
      ],
    );
  }
}
