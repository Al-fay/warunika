import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/id.dart';
import 'package:warunika/core/utils/payment_icons.dart';
import 'package:warunika/models/pay_method.dart';

Future<PayMethod?> showPaymentMethodSheet(
  BuildContext context, {
  PayMethod? initial,
  required bool Function(String name) isDuplicate,
  Future<bool> Function()? onDelete,
}) {
  return showModalBottomSheet<PayMethod>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _PaymentMethodForm(
      initial: initial,
      isDuplicate: isDuplicate,
      onDelete: onDelete,
    ),
  );
}

final _iconKeys = paymentIcons.keys.toList();

class _PaymentMethodForm extends StatefulWidget {
  const _PaymentMethodForm({
    this.initial,
    required this.isDuplicate,
    this.onDelete,
  });

  final PayMethod? initial;
  final bool Function(String name) isDuplicate;
  final Future<bool> Function()? onDelete;

  @override
  State<_PaymentMethodForm> createState() => _PaymentMethodFormState();
}

class _PaymentMethodFormState extends State<_PaymentMethodForm> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _note = TextEditingController(text: widget.initial?.note);
  late String _iconKey = widget.initial?.iconKey ?? _iconKeys.first;
  late bool _isCash = widget.initial?.isCash ?? false;
  late bool _active = widget.initial?.isActive ?? true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final method = PayMethod(
      id: widget.initial?.id ?? generateId(),
      name: _name.text.trim(),
      iconKey: _iconKey,
      isCash: _isCash,
      note: _note.text.trim(),
      isActive: _active,
    );

    final error = method.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    if (widget.isDuplicate(method.name)) {
      setState(() => _error = 'Metode "${method.name}" sudah ada');
      return;
    }
    Navigator.pop(context, method);
  }

  Future<void> _delete() async {
    final deleted = await widget.onDelete!();
    if (deleted && mounted) Navigator.pop(context);
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final isEdit = widget.initial != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEdit ? 'Edit Metode Pembayaran' : 'Tambah Metode Pembayaran',
              style: AppTypography.getText(
                size: 18,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.md,
            _label('Nama Metode'),
            ShadInput(
              controller: _name,
              placeholder: const Text('Contoh: GoPay, OVO, Bayar Nanti'),
              onChanged: (_) => _clearError(),
            ),
            AppSpacing.md,
            _label('Ikon'),
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _iconKeys.length,
                separatorBuilder: (_, _) => AppSpacing.smH,
                itemBuilder: (context, index) => _iconOption(_iconKeys[index]),
              ),
            ),
            AppSpacing.md,
            _label('Catatan (opsional)'),
            ShadInput(
              controller: _note,
              placeholder: const Text('Contoh: Scan di meja kasir'),
            ),
            AppSpacing.md,
            ShadSwitch(
              value: _isCash,
              onChanged: (v) => setState(() => _isCash = v),
              label: const Text('Pembayaran tunai'),
              sublabel: const Text(
                'Kasir mengisi uang diterima, kembalian dihitung otomatis',
              ),
            ),
            AppSpacing.sm,
            ShadSwitch(
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              label: const Text('Metode aktif'),
              sublabel: const Text(
                'Metode nonaktif tidak muncul di pembayaran',
              ),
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
              child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Metode'),
            ),
            if (isEdit && widget.onDelete != null) ...[
              AppSpacing.sm,
              ShadButton.ghost(
                height: 48,
                foregroundColor: colors.destructive,
                leading: const Icon(LucideIcons.trash2, size: 18),
                onPressed: _delete,
                child: const Text('Hapus Metode'),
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

  Widget _iconOption(String key) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = key == _iconKey;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _iconKey = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: selected ? colors.primary.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? colors.primary : colors.border),
        ),
        child: Icon(paymentIcons[key], color: selected ? colors.primary : null),
      ),
    );
  }
}
