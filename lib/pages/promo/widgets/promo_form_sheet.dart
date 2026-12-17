import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/components/thousands_formatter.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/id.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/promo.dart';

Future<Promo?> showPromoFormSheet(
  BuildContext context, {
  Promo? initial,
  required bool Function(String code) isDuplicate,
  Future<bool> Function()? onDelete,
}) {
  return showModalBottomSheet<Promo>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _PromoForm(
      initial: initial,
      isDuplicate: isDuplicate,
      onDelete: onDelete,
    ),
  );
}

class _PromoForm extends StatefulWidget {
  const _PromoForm({this.initial, required this.isDuplicate, this.onDelete});

  final Promo? initial;
  final bool Function(String code) isDuplicate;
  final Future<bool> Function()? onDelete;

  @override
  State<_PromoForm> createState() => _PromoFormState();
}

class _PromoFormState extends State<_PromoForm> {
  late final _code = TextEditingController(text: widget.initial?.code);
  late final _description = TextEditingController(
    text: widget.initial?.description,
  );
  late final _value = TextEditingController(
    text: widget.initial == null
        ? null
        : widget.initial!.type == PromoType.percent
        ? '${widget.initial!.value}'
        : formatThousands(widget.initial!.value),
  );
  late final _min = TextEditingController(
    text: (widget.initial?.minPurchase ?? 0) == 0
        ? ''
        : formatThousands(widget.initial!.minPurchase),
  );
  late final _max = TextEditingController(
    text: formatThousandsOrEmpty(widget.initial?.maxDiscount),
  );

  late PromoType _type = widget.initial?.type ?? PromoType.percent;
  late bool _active = widget.initial?.isActive ?? true;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _description.dispose();
    _value.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  Promo _build() => Promo(
    id: widget.initial?.id ?? generateId(),
    code: _code.text.trim().toUpperCase(),
    description: _description.text.trim(),
    type: _type,
    value: parseThousands(_value.text) ?? 0,
    minPurchase: parseThousands(_min.text) ?? 0,
    maxDiscount: _type == PromoType.percent ? parseThousands(_max.text) : null,
    isActive: _active,
  );

  void _submit() {
    final promo = _build();

    final error = promo.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    if (widget.isDuplicate(promo.code)) {
      setState(() => _error = 'Kode ${promo.code} sudah ada');
      return;
    }

    Navigator.pop(context, promo);
  }

  Future<void> _delete() async {
    final deleted = await widget.onDelete!();
    if (deleted && mounted) Navigator.pop(context);
  }

  void _clearError() => setState(() => _error = null);

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final isEdit = widget.initial != null;
    final isPercent = _type == PromoType.percent;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEdit ? 'Edit Promo' : 'Tambah Promo',
              style: AppTypography.getText(
                size: 18,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.md,
            _label('Kode Promo'),
            ShadInput(
              controller: _code,
              placeholder: const Text('Contoh: HEMAT5RB'),
              inputFormatters: isPercent
                  ? [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ]
                  : [const ThousandsFormatter()],
              onChanged: (_) => _clearError(),
            ),
            AppSpacing.md,
            _label('Keterangan (opsional)'),
            ShadInput(
              controller: _description,
              placeholder: const Text('Contoh: Diskon akhir pekan'),
            ),
            AppSpacing.md,
            _label('Jenis Potongan'),
            Row(
              spacing: 8,
              children: [
                Expanded(child: _typeOption('Persen (%)', PromoType.percent)),
                Expanded(child: _typeOption('Nominal (Rp)', PromoType.amount)),
              ],
            ),
            AppSpacing.md,
            _label(isPercent ? 'Besar Persen' : 'Besar Potongan'),
            ShadInput(
              controller: _value,
              placeholder: Text(isPercent ? '10' : '5000'),
              keyboardType: TextInputType.number,
              leading: isPercent ? null : const Text('Rp'),
              trailing: isPercent ? const Text('%') : null,
              inputFormatters: isPercent
                  ? [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ]
                  : [const ThousandsFormatter()],
              onChanged: (_) => _clearError(),
            ),
            AppSpacing.md,
            _label('Minimal Belanja (opsional)'),
            ShadInput(
              controller: _min,
              placeholder: const Text('0'),
              keyboardType: TextInputType.number,
              leading: const Text('Rp'),
              inputFormatters: [const ThousandsFormatter()],
              onChanged: (_) => _clearError(),
            ),
            if (isPercent) ...[
              AppSpacing.md,
              _label('Batas Maksimal Potongan (opsional)'),
              ShadInput(
                controller: _max,
                placeholder: const Text('Kosongkan kalau tanpa batas'),
                keyboardType: TextInputType.number,
                leading: const Text('Rp'),
                inputFormatters: [const ThousandsFormatter()],
                onChanged: (_) => _clearError(),
              ),
            ],
            AppSpacing.md,
            _preview(),
            AppSpacing.md,
            ShadSwitch(
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              label: const Text('Promo aktif'),
              sublabel: const Text('Promo nonaktif tidak muncul di pembayaran'),
            ),
            if (_error != null) ...[
              AppSpacing.sm,
              Text(
                _error!,
                style: AppTypography.getText(
                  size: 12,
                  color: colors.destructive,
                ),
              ),
            ],
            AppSpacing.lg,
            ShadButton(
              height: 48,
              onPressed: _submit,
              child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Promo'),
            ),
            if (isEdit && widget.onDelete != null) ...[
              AppSpacing.sm,
              ShadButton.ghost(
                height: 48,
                foregroundColor: colors.destructive,
                leading: const Icon(LucideIcons.trash2, size: 18),
                onPressed: _delete,
                child: const Text('Hapus Promo'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTypography.getText(
          size: 13,
          weight: AppTypography.semibold,
          color: ShadTheme.of(context).colorScheme.foreground,
        ),
      ),
    );
  }

  Widget _typeOption(String text, PromoType type) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = _type == type;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: selected ? 0.08 : 0),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: selected ? colors.primary : colors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() {
            if (_type != type) _value.clear();
            _type = type;
            _error = null;
          }),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                text,
                style: AppTypography.getText(
                  size: 13,
                  weight: selected ? AppTypography.bold : AppTypography.regular,
                  color: selected ? colors.primary : colors.foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    final colors = ShadTheme.of(context).colorScheme;
    final promo = _build();
    if (promo.validate() != null) return const SizedBox.shrink();

    final sample = promo.minPurchase > 100000 ? promo.minPurchase : 100000;
    final discount = promo.amountFor(sample);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Contoh: belanja ${rupiah(sample)} → potongan ${rupiah(discount)}',
        style: AppTypography.getText(size: 12, color: colors.mutedForeground),
      ),
    );
  }
}
