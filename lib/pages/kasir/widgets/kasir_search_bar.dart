import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'square_icon_button.dart';

class KasirSearchBar extends StatelessWidget {
  const KasirSearchBar({
    super.key,
    required this.cartCount,
    required this.onChanged,
    required this.onScan,
    required this.onCart,
  });

  final int cartCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onScan;
  final VoidCallback onCart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: ShadInput(
              placeholder: const Text('Cari menu, SKU, atau kode'),
              leading: const Icon(LucideIcons.search, size: 18),
              onChanged: onChanged,
            ),
          ),
          SquareIconButton(
            icon: LucideIcons.qrCode,
            label: 'Scan kode',
            onTap: onScan,
          ),
          Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            backgroundColor: ShadTheme.of(context).colorScheme.primary,
            textColor: ShadTheme.of(context).colorScheme.primaryForeground,
            child: SquareIconButton(
              icon: LucideIcons.shoppingBag,
              label: 'Keranjang',
              onTap: onCart,
            ),
          ),
        ],
      ),
    );
  }
}
