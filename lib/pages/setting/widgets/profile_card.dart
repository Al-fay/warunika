import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.name,
    required this.detail,
    this.plan,
    required this.onEdit,
  });

  final String name;
  final String detail;
  final String? plan;
  final VoidCallback onEdit;

  String get _initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: colors.primary.withValues(alpha: 0.08),
            child: Text(
              _initials,
              style: AppTypography.getText(
                size: 17,
                weight: AppTypography.bold,
                color: colors.primary,
              ),
            ),
          ),
          AppSpacing.mdH,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.getText(
                    size: 17,
                    weight: AppTypography.bold,
                    color: colors.foreground,
                  ),
                ),
                if (plan != null)
                  Text(
                    plan!,
                    style: AppTypography.getText(
                      size: 12,
                      weight: AppTypography.semibold,
                      color: colors.secondary,
                    ),
                  ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.getText(
                    size: 13,
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.mdH,
          ShadButton.outline(onPressed: onEdit, child: Text('Edit')),
        ],
      ),
    );
  }
}
