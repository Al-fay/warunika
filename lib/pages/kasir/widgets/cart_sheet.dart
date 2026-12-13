import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/pages/kasir/widgets/square_icon_button.dart';

import 'quantity_stepper.dart';

Future<void> showCartSheet(
  BuildContext context, {
  required List<CartItem> cart,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => CartSheet(cart: cart),
  );
}

class CartSheet extends StatefulWidget {
  const CartSheet({super.key, required this.cart});

  final List<CartItem> cart;

  @override
  State<CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<CartSheet> {
  @override
  Widget build(BuildContext context) {
    final count = widget.cart.fold<int>(0, (sum, item) => sum + item.qty);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Text(
            'Keranjang Pesanan',
            maxLines: 1,
            overflow: TextOverflow.ellipsis, // biar jadi ...
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          ShadBadge.secondary(child: Text('$count item')),
          TextButton(
            onPressed: () {},
            child: Text(
              'Kosongkan',
              style: TextStyle(
                color: ShadTheme.of(context).colorScheme.primary,
              ),
            ),
          ),
          SquareIconButton(
            icon: LucideIcons.x,
            label: 'Tutup',
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _itemTile(CartItem item) {
    final colors = ShadTheme.of(context).colorScheme;
    
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Row(
        spacing: 8,
        children: [
Expanded(
  child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
  Text(
    item.product.name,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  )
],
  ),)
      ],),
      );
  }
}
