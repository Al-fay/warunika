import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/components/thousands_formatter.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/id.dart';
import 'package:warunika/core/utils/thousands.dart';
import 'package:warunika/models/product_option.dart';

Future<OptionGroup?> showOptionGroupSheet(
  BuildContext context, {
  OptionGroup? initial,
}) {
  return showModalBottomSheet<OptionGroup>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _OptionGroupForm(initial: initial),
  );
}

class _ChoiceDraft {
  _ChoiceDraft({
    String? id,
    String label = '',
    int extra = 0,
    this.isDefault = false,
  }) : id = id ?? generateId(),
       name = TextEditingController(text: label),
       price = TextEditingController(
         text: extra == 0 ? '' : formatThousands(extra),
       );

  final String id;
  final TextEditingController name;
  final TextEditingController price;
  bool isDefault;

  void dispose() {
    name.dispose();
    price.dispose();
  }
}

class _OptionGroupForm extends StatefulWidget {
  const _OptionGroupForm({this.initial});

  final OptionGroup? initial;

  @override
  State<_OptionGroupForm> createState() => _OptionGroupFormState();
}

class _OptionGroupFormState extends State<_OptionGroupForm> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late bool _required = widget.initial?.isRequired ?? false;
  late bool _multiple = widget.initial?.allowMultiple ?? false;

  late final List<_ChoiceDraft> _choices = [
    for (final c in widget.initial?.choices ?? const <OptionChoice>[])
      _ChoiceDraft(
        id: c.id,
        label: c.name,
        extra: c.extraPrice,
        isDefault: c.isDefault,
      ),
  ];

  final List<_ChoiceDraft> _removed = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_choices.isEmpty) _choices.add(_ChoiceDraft());
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in [..._choices, ..._removed]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addChoice() => setState(() => _choices.add(_ChoiceDraft()));

  void _removeChoice(_ChoiceDraft draft) {
    setState(() {
      _choices.remove(draft);
      _removed.add(draft);
    });
  }

  void _setDefault(_ChoiceDraft draft, bool value) {
    setState(() {
      if (value && !_multiple) {
        for (final c in _choices) {
          c.isDefault = false;
        }
      }
      draft.isDefault = value;
    });
  }

  void _setMultiple(bool value) {
    setState(() {
      _multiple = value;
      if (!value) {
        var seen = false;
        for (final c in _choices) {
          if (c.isDefault && seen) c.isDefault = false;
          if (c.isDefault) seen = true;
        }
      }
    });
  }

  void _submit() {
    final group = OptionGroup(
      id: widget.initial?.id ?? generateId(),
      name: _name.text.trim(),
      isRequired: _required,
      allowMultiple: _multiple,
      choices: [
        for (final c in _choices)
          if (c.name.text.trim().isNotEmpty || c.price.text.isNotEmpty)
            OptionChoice(
              id: c.id,
              name: c.name.text.trim(),
              extraPrice: parseThousands(c.price.text) ?? 0,
              isDefault: c.isDefault,
            ),
      ],
    );

    final error = group.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, group);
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
              isEdit ? 'Edit Grup Varian' : 'Tambah Grup Varian',
              style: AppTypography.getText(
                size: 18,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.md,
            _label('Nama Grup'),
            ShadInput(
              controller: _name,
              placeholder: const Text(
                'Contoh: Ukuran, Jenis Oli, Tingkat Pedas',
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            AppSpacing.md,
            ShadSwitch(
              value: _required,
              onChanged: (v) => setState(() => _required = v),
              label: const Text('Wajib dipilih'),
              sublabel: const Text(
                'Kasir harus memilih sebelum menambah pesanan',
              ),
            ),
            AppSpacing.sm,
            ShadSwitch(
              value: _multiple,
              onChanged: _setMultiple,
              label: const Text('Boleh pilih banyak'),
              sublabel: const Text('Matikan kalau hanya boleh satu pilihan'),
            ),
            AppSpacing.md,
            _label('Pilihan'),
            for (final c in _choices) _choiceRow(c),
            ShadButton.outline(
              leading: const Icon(LucideIcons.plus, size: 16),
              onPressed: _addChoice,
              child: const Text('Tambah Pilihan'),
            ),
            AppSpacing.xs,
            Text(
              'Ikon centang menandai pilihan bawaan',
              style: AppTypography.getText(
                size: 12,
                color: colors.mutedForeground,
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
              child: const Text('Simpan Grup'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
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

  Widget _choiceRow(_ChoiceDraft c) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      key: ValueKey(c.id),
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: ShadInput(
              controller: c.name,
              placeholder: Text('Nama pilihan'),
            ),
          ),
          AppSpacing.smH,
          Expanded(
            flex: 2,
            child: ShadInput(
              controller: c.price,
              placeholder: Text('+ Harga'),
              keyboardType: TextInputType.number,
              inputFormatters: [const ThousandsFormatter(maxDigits: 7)],
            ),
          ),
          IconButton(
            tooltip: 'Pilihan bawaan',
            visualDensity: VisualDensity.compact,
            onPressed: () => _setDefault(c, !c.isDefault),
            icon: Icon(
              c.isDefault ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 20,
              color: c.isDefault ? colors.primary : colors.mutedForeground,
            ),
          ),
          IconButton(
            tooltip: 'Hapus pilihan',
            visualDensity: VisualDensity.compact,
            onPressed: _choices.length > 1 ? () => _removeChoice(c) : null,
            icon: Icon(LucideIcons.x, size: 18),
          ),
        ],
      ),
    );
  }
}
