import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/store_profile.dart';

Future<StoreProfile?> showStoreProfileSheet(
  BuildContext context, {
  required StoreProfile initial,
}) {
  return showModalBottomSheet<StoreProfile>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ShadTheme.of(context).colorScheme.card,
    builder: (_) => _StoreProfileForm(initial: initial),
  );
}

class _StoreProfileForm extends StatefulWidget {
  const _StoreProfileForm({required this.initial});

  final StoreProfile initial;

  @override
  State<_StoreProfileForm> createState() => _StoreProfileFormState();
}

class _StoreProfileFormState extends State<_StoreProfileForm> {
  late final _name = TextEditingController(text: widget.initial.name);
  late final _address = TextEditingController(text: widget.initial.address);
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    final profile = StoreProfile(
      name: _name.text.trim(),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
    );

    final problem = profile.validate();

    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    Navigator.pop(context, profile);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Data Toko',
              style: AppTypography.getText(
                size: 18,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.md,
            _field('Nama Toko', _name, 'Contoh: Kopi Senja', max: 32),
            _field(
              'Alamat (opsional)',
              _address,
              'Contoh: Jl. Merdeka 1, Pemalang',
            ),
            _field(
              'Telepon (opsional)',
              _phone,
              '0812-3456-7890',
              max: 20,
              type: TextInputType.phone,
              extra: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-() ]')),
              ],
            ),
            _field(
              'Email (opsional)',
              _email,
              'toko@email.com',
              max: 60,
              type: TextInputType.emailAddress,
            ),
            if (_error != null)
              Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  style: AppTypography.getText(
                    size: 12,
                    color: colors.destructive,
                  ),
                ),
              ),
            AppSpacing.sm,
            ShadButton(
              height: 48,
              onPressed: _submit,
              child: Text('Simpan Data Toko'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String placeholder, {
    int max = 64,
    TextInputType? type,
    List<TextInputFormatter> extra = const [],
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: AppTypography.getText(
                size: 13,
                weight: AppTypography.semibold,
                color: ShadTheme.of(context).colorScheme.foreground,
              ),
            ),
          ),
          ShadInput(
            controller: controller,
            placeholder: Text(placeholder),
            keyboardType: type,
            inputFormatters: [LengthLimitingTextInputFormatter(max), ...extra],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        ],
      ),
    );
  }
}
