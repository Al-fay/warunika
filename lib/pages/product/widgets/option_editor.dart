import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/product_option.dart';
import 'package:warunika/pages/product/widgets/option_group_sheet.dart';

class OptionEditor extends StatelessWidget {
  const OptionEditor({
    super.key,
    required this.groups,
    required this.onChanged,
    this.error,
  });

  final List<OptionGroup> groups;
  final ValueChanged<List<OptionGroup>> onChanged;
  final String? error;

  Future<void> _add(BuildContext context) async {
    final result = await showOptionGroupSheet(context);
    if (result != null) onChanged([...groups, result]);
  }

  Future<void> _edit(BuildContext context, int index) async {
    final result = await showOptionGroupSheet(context, initial: groups[index]);
    if (result == null) return;

    final updated = [...groups];
    updated[index] = result;
    onChanged(updated);
  }

  void _remove(int index) {
    onChanged([...groups]..removeAt(index));
  }

  String _summary(OptionGroup g) => g.choices
      .map(
        (e) =>
            e.extraPrice > 0 ? '${e.name} (+${rupiah(e.extraPrice)})' : e.name,
      )
      .join(' . ');

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Varian Opsional',
                  style: AppTypography.getText(
                    size: 13,
                    weight: AppTypography.semibold,
                    color: colors.foreground,
                  ),
                ),
              ),
              ShadButton.outline(
                size: ShadButtonSize.sm,
                leading: Icon(LucideIcons.plus, size: 16),
                onPressed: () => _add(context),
                child: Text('Tambah Grup'),
              ),
            ],
          ),
          AppSpacing.sm,
          if (groups.isEmpty)
            Text(
              'Contoh: Ukuran, Jenis Oli, Tingkat Pedas, Topping. '
              'Kosongkan kalau produk tidak punya pilihan.',
              style: AppTypography.getText(
                size: 12,
                color: colors.mutedForeground,
              ),
            ),
          for (var i = 0; i < groups.length; i++) _groupCard(context, i),
          if (error != null) ...[
            AppSpacing.xs,
            Text(
              error!,
              style: AppTypography.getText(size: 12, color: colors.destructive),
            ),
          ],
        ],
      ),
    );
  }

  Widget _groupCard(BuildContext context, int index) {
    final colors = ShadTheme.of(context).colorScheme;
    final g = groups[index];

    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.muted,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _edit(context, index),
          child: Padding(
            padding: EdgeInsetsGeometry.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.getText(
                          size: 14,
                          weight: AppTypography.semibold,
                          color: colors.foreground,
                        ),
                      ),
                      Text(
                        '${g.isRequired ? 'Wajib' : 'Opsional'} • '
                        '${g.allowMultiple ? 'Pilih banyak' : 'Pilih satu'}',
                        style: AppTypography.getText(
                          size: 12,
                          color: g.isRequired
                              ? colors.primary
                              : colors.mutedForeground,
                        ),
                      ),
                      AppSpacing.xs,
                      Text(
                        _summary(g),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.getText(
                          size: 12,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus Grup',
                  onPressed: () => _remove(index),
                  icon: Icon(
                    LucideIcons.trash2,
                    size: 18,
                    color: colors.destructive,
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
