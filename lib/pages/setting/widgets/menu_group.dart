import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';

class MenuItem {
  const MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? subtitle;
  final Color? subtitleColor;
}

class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.title, required this.items});

  final String title;
  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text(
            title,
            style: AppTypography.getText(
              size: 13,
              weight: AppTypography.medium,
              color: colors.mutedForeground,
            ),
          ),
        ),
        AppSpacing.sm,
        Material(
          color: colors.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: colors.border),
                _tile(context, items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, MenuItem item) {
    final colors = ShadTheme.of(context).colorScheme;

    return ListTile(
      onTap: item.onTap,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colors.muted,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.border),
        ),
        child: Icon(item.icon, size: 20, color: colors.foreground),
      ),
      title: Text(
        item.title,
        style: AppTypography.getText(
          size: 14,
          weight: AppTypography.medium,
          color: colors.foreground,
        ),
      ),
      subtitle: item.subtitle == null
          ? null
          : Text(
              item.subtitle!,
              style: AppTypography.getText(
                size: 12,
                color: item.subtitleColor ?? colors.mutedForeground,
              ),
            ),
      trailing: Icon(
        LucideIcons.chevronRight,
        size: 18,
        color: colors.mutedForeground,
      ),
    );
  }
}
