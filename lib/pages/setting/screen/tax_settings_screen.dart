import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/tax_settings.dart';

class TaxSettingsScreen extends StatefulWidget {
  const TaxSettingsScreen({super.key});

  @override
  State<TaxSettingsScreen> createState() => _TaxSettingsScreenState();
}

class _TaxSettingsScreenState extends State<TaxSettingsScreen> {
  final _repo = SettingsRepository();
  final _taxName = TextEditingController();
  final _taxPercent = TextEditingController();
  final _servicePercent = TextEditingController();

  bool _taxEnabled = true;
  bool _serviceEnabled = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  TaxSettings _saved = TaxSettings();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _taxName.dispose();
    _taxPercent.dispose();
    _servicePercent.dispose();
    super.dispose();
  }

  void _toast(String title, String message, {bool error = false}) {
    final toast = error
        ? ShadToast.destructive(title: Text(title), description: Text(message))
        : ShadToast(title: Text(title), description: Text(message));

    ShadToaster.of(context).show(toast);
  }

  void _changed() => setState(() => _error = null);

  Future<void> _load() async {
    try {
      final s = await _repo.getTaxSettings();
      if (!mounted) return;
      setState(() {
        _saved = s;
        _taxEnabled = s.taxEnabled;
        _serviceEnabled = s.serviceEnabled;
        _taxName.text = s.taxName;
        _taxPercent.text = '${s.taxPercent}';
        _servicePercent.text = '${s.servicePercent}';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Terjadi kesalahan', 'Gagal memuat pengaturan', error: true);
    }
  }

  TaxSettings _current() => TaxSettings(
    taxEnabled: _taxEnabled,
    taxName: _taxName.text.trim(),
    taxPercent: int.tryParse(_taxPercent.text) ?? 0,
    serviceEnabled: _serviceEnabled,
    servicePercent: int.tryParse(_servicePercent.text) ?? 0,
  );

  bool get _dirty => !mapEquals(_current().toMap(), _saved.toMap());

  Future<void> _save() async {
    if (_taxEnabled && _taxPercent.text.isEmpty) {
      setState(() => _error = 'Persen pajak wajib diisi');
      return;
    }
    if (_serviceEnabled && _servicePercent.text.isEmpty) {
      setState(() => _error = 'Persen biaya layanan wajib diisi');
      return;
    }

    final settings = _current();
    final problem = settings.validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() => _saving = true);

    try {
      await _repo.saveTaxSettings(settings);
      if (!mounted) return;
      setState(() {
        _saved = settings;
        _saving = false;
        _error = null;
      });
      _toast('Berhasil', 'Pengaturan disimpan');
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast('Terjadi kesalahan', 'Gagal menyimpan pengaturan', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Pajak & Biaya Lainnya',
          style: AppTypography.getText(
            size: 17,
            weight: AppTypography.bold,
            color: colors.foreground,
          ),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.all(16),
              children: [
                _card(
                  title: 'Pajak',
                  subtitle:
                      'Dihitung dari harga setelah diskon dan biaya layanan',
                  value: _taxEnabled,
                  onToggle: (v) => setState(() {
                    _taxEnabled = v;
                    _error = null;
                  }),
                  children: [
                    _label('Nama Pajak'),
                    ShadInput(
                      controller: _taxName,
                      enabled: _taxEnabled,
                      placeholder: Text('Contoh: PB1, PPN'),
                      inputFormatters: [LengthLimitingTextInputFormatter(20)],
                      onChanged: (_) => _changed(),
                    ),
                    AppSpacing.md,
                    _label('Besar Pajak'),
                    _percentField(_taxPercent, enabled: _taxEnabled),
                  ],
                ),
                AppSpacing.md,
                _card(
                  title: 'Biaya Layanan',
                  subtitle:
                      'Service charge, dihitung dari harga setelah diskon',
                  value: _serviceEnabled,
                  onToggle: (v) => setState(() {
                    _serviceEnabled = v;
                    _error = null;
                  }),
                  children: [
                    _label('Besar biaya layanan'),
                    _percentField(_servicePercent, enabled: _serviceEnabled),
                  ],
                ),
                AppSpacing.md,
                _preview(),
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
                  enabled: _dirty && !_saving,
                  onPressed: _save,
                  child: Text(_saving ? 'Menyimpan...' : 'Simpan Pengaturan'),
                ),
              ],
            ),
    );
  }

  Widget _card({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onToggle,
    required List<Widget> children,
  }) {
    final colors = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShadSwitch(
            value: value,
            onChanged: onToggle,
            label: Text(title),
            sublabel: Text(subtitle),
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: value ? 1 : 0.5,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _percentField(
    TextEditingController controller, {
    required bool enabled,
  }) {
    return ShadInput(
      controller: controller,
      enabled: enabled,
      placeholder: const Text('0'),
      keyboardType: TextInputType.number,
      trailing: const Text('%'),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(3),
      ],
      onChanged: (_) => _changed(),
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

  Widget _preview() {
    final colors = ShadTheme.of(context).colorScheme;
    final settings = _current();
    if (settings.validate() != null) return const SizedBox.shrink();

    const sample = 100000;
    final b = settings.calculate(subtotal: sample);

    Widget row(String label, int value, {bool bold = false}) => Padding(
      padding: EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.getText(
              size: 13,
              weight: bold ? AppTypography.bold : AppTypography.regular,
              color: bold ? colors.foreground : colors.mutedForeground,
            ),
          ),
          Text(
            rupiah(value),
            style: AppTypography.getText(
              size: 13,
              weight: bold ? AppTypography.bold : AppTypography.regular,
              color: colors.foreground,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Contoh Perhitungan',
            style: AppTypography.getText(
              size: 13,
              weight: AppTypography.semibold,
              color: colors.foreground,
            ),
          ),
          row('Subtotal', b.subtotal),
          if (settings.serviceEnabled) row(b.serviceLabel, b.service),
          if (settings.taxEnabled) row(b.taxLabel, b.tax),
          const Divider(height: 20),
          row('Total', b.total, bold: true),
        ],
      ),
    );
  }
}
