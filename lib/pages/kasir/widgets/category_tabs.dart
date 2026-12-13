import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'square_icon_button.dart';

class CategoryTabs extends StatelessWidget {
  const CategoryTabs({
    super.key,
    required this.counts,
    required this.selected,
    required this.onSelected,
    required this.isGrid,
    required this.onToggleView,
  });

  final Map<String, int> counts;
  final String selected;
  final ValueChanged<String> onSelected;
  final bool isGrid;
  final VoidCallback onToggleView;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  for (final entry in counts.entries)
                    ChoiceChip(
                      label: Text('${entry.key} (${entry.value})'),
                      selected: entry.key == selected,
                      showCheckmark: false,
                      selectedColor: colors.primary,
                      backgroundColor: colors.card,
                      side: BorderSide(color: colors.border),
                      labelStyle: TextStyle(
                        color: entry.key == selected
                            ? colors.primaryForeground
                            : colors.foreground,
                      ),
                      onSelected: (_) => onSelected(entry.key),
                    ),
                ],
              ),
            ),
          ),
          SquareIconButton(
            icon: isGrid ? LucideIcons.list : LucideIcons.layoutGrid,
            label: isGrid ? 'Tampilan list' : 'Tampilan grid',
            onTap: onToggleView,
          ),
        ],
      ),
    );
  }
}
