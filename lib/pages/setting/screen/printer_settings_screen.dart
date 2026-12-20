import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/printing/esc_pos.dart';
import 'package:warunika/core/printing/printer_service.dart';
import 'package:warunika/core/printing/receipt_builder.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/models/receipt_settings.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/models/store_profile.dart';

class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  final _repo = SettingsRepository();
  final _footer = TextEditingController();

  int _paperMm = 58;
  bool _autoPrint = false;
  int? _columns;
  String? _mac;
  String? _name;

  StoreProfile _store = const StoreProfile();
  ReceiptSettings _saved = const ReceiptSettings();
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _footer.dispose();
    super.dispose();
  }

  void _toast(String title, String message, {bool error = false}) {
    final toast = error
        ? ShadToast.destructive(title: Text(title), description: Text(message))
        : ShadToast(title: Text(title), description: Text(message));
    ShadToaster.of(context).show(toast);
  }

  Future<void> _load() async {
    try {
      final s = await _repo.getReceiptSettings();
      final store = await _repo.getStoreProfile();
      if (!mounted) return;

      setState(() {
        _store = store;
        _saved = s;
        _footer.text = s.footer;
        _paperMm = s.paperMm;
        _autoPrint = s.autoPrint;
        _mac = s.printerMac;
        _name = s.printerName;
        _columns = s.columns;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Terjadi kesalahan', 'Gagal memuat pengaturan', error: true);
    }
  }

  ReceiptSettings _current() => ReceiptSettings(
    footer: _footer.text,
    paperMm: _paperMm,
    autoPrint: _autoPrint,
    columns: _columns,
    printerMac: _mac,
    printerName: _name,
  );

  bool get _dirty => !mapEquals(_current().toMap(), _saved.toMap());

  Future<void> _save() async {
    final s = _current();
    final problem = s.validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() => _saving = true);
    try {
      await _repo.saveReceiptSettings(s);
      if (!mounted) return;
      setState(() {
        _saved = s;
        _saving = false;
        _error = null;
      });

      _toast('Berhasil', 'Pengaturan struk disimpan');
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast('Terjadi kesalahan', 'Gagal menyimpan pengaturan', error: true);
    }
  }

  void _changed() => setState(() => _error = null);

  Future<void> _pickPrinter() async {
    final List<BluetoothInfo> devices;
    try {
      devices = await PrinterService.instance.pairedPrinters();
    } on PrintException catch (e) {
      _toast('Printer', e.message, error: true);
      return;
    } catch (_) {
      _toast('Printer', 'Gagal membaca perangkat Bluetooth', error: true);
      return;
    }
    if (!mounted) return;

    final colors = ShadTheme.of(context).colorScheme;
    final picked = await showModalBottomSheet<BluetoothInfo>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: colors.card,
      builder: (sheetContext) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pilih Printer',
              style: AppTypography.getText(
                size: 16,
                weight: AppTypography.bold,
                color: colors.foreground,
              ),
            ),
            AppSpacing.sm,
            if (devices.isEmpty)
              Text(
                'Belum ada perangkat Bluetooth yang dipasangkan. Pasangkan '
                'printer lewat Pengaturan Bluetooth di HP, lalu kembali ke sini.',
                style: AppTypography.getText(
                  size: 13,
                  color: colors.mutedForeground,
                ),
              ),
            for (final d in devices)
              ListTile(
                leading: const Icon(LucideIcons.printer),
                title: Text(d.name),
                subtitle: Text(d.macAdress),
                onTap: () => Navigator.pop(sheetContext, d),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;

    await PrinterService.instance.disconnect(); // putuskan printer lama
    setState(() {
      _mac = picked.macAdress;
      _name = picked.name;
      _error = null;
    });
    await _save();
  }

  Future<void> _testPrint() async {
    final mac = _mac;
    if (mac == null) return;

    setState(() => _testing = true);
    try {
      final s = _current();
      final bytes = EscPos.encode(ReceiptBuilder.build(_sample(), s, _store));
      await PrinterService.instance.print(bytes, mac: mac);
      if (mounted) _toast('Tes cetak terkirim', 'Periksa hasil di printer');
    } on PrintException catch (e) {
      if (mounted) _toast('Gagal mencetak', e.message, error: true);
    } catch (_) {
      if (mounted) {
        _toast('Gagal mencetak', 'Terjadi kesalahan pada printer', error: true);
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _calibrate() async {
    final mac = _mac;
    if (mac == null) return;

    setState(() => _testing = true);
    try {
      final bytes = EscPos.encode(ReceiptBuilder.calibration(_paperMm));
      await PrinterService.instance.print(bytes, mac: mac);
      if (mounted) {
        _toast('Kalibrasi tercetak', 'Pilih baris terpanjang yang masih utuh');
      }
    } on PrintException catch (e) {
      if (mounted) _toast('Gagal mencetak', e.message, error: true);
    } catch (_) {
      if (mounted) {
        _toast('Gagal mencetak', 'Terjadi kesalahan pada printer', error: true);
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Sale _sample() => Sale(
    id: '3f2b8c1e-0000-0000-0000-000000000000',
    createdAt: DateTime.now(),
    items: const [
      SaleItem(
        productName: 'Kopi Susu Gula Aren',
        unitPrice: 22000,
        qty: 2,
        options: ['Large', 'Less Ice'],
      ),
      SaleItem(productName: 'Croissant', unitPrice: 20000, qty: 1, options: []),
    ],
    subtotal: 64000,
    discount: 5000,
    discountLabel: 'HEMAT5RB',
    service: 0,
    tax: 5900,
    taxLabel: 'PB1 10%',
    total: 64900,
    paymentMethod: 'Tunai',
    paid: 70000,
    change: 5100,
  );

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Printer & Struk Belanja',
          style: AppTypography.getText(
            size: 17,
            weight: AppTypography.bold,
            color: colors.foreground,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(16),
              children: [
                _card('Printer', [
                  _printerRow(),
                  AppSpacing.md,
                  _label('Ukuran kertas'),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(child: _paperOption(58)),
                      Expanded(child: _paperOption(80)),
                    ],
                  ),
                  AppSpacing.md,
                  _label('Lebar cetak (karakter per baris)'),
                  _widthControl(),
                  AppSpacing.md,
                  ShadSwitch(
                    value: _autoPrint,
                    onChanged: (v) => setState(() => _autoPrint = v),
                    label: const Text('Cetak otomatis setelah bayar'),
                    sublabel: const Text('Kalau mati, kasir ditanya dulu'),
                  ),
                ]),
                AppSpacing.md,
                _card('Isi Struk', [
                  Text(
                    'Nama, alamat, dan telepon di bagian atas struk diambil dari Data Toko '
                    '(Pengaturan > Edit di kartu profil).',
                    style: AppTypography.getText(
                      size: 12,
                      color: ShadTheme.of(context).colorScheme.mutedForeground,
                    ),
                  ),
                  AppSpacing.md,
                  _label('Catatan bawah (opsional)'),
                  ShadInput(
                    controller: _footer,
                    placeholder: const Text('Contoh: Terima kasih'),
                    inputFormatters: [LengthLimitingTextInputFormatter(64)],
                    onChanged: (_) => _changed(),
                  ),
                ]),
                AppSpacing.md,
                _card('Pratinjau', [_preview()]),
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
                AppSpacing.md,
              ],
            ),
    );
  }

  Widget _card(String title, List<Widget> children) {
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
          Text(
            title,
            style: AppTypography.getText(
              size: 15,
              weight: AppTypography.bold,
              color: colors.foreground,
            ),
          ),
          AppSpacing.md,
          ...children,
        ],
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

  Widget _printerRow() {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = _mac != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(LucideIcons.printer, color: colors.primary),
            ),
            AppSpacing.mdH,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selected
                        ? (_name ?? 'Printer')
                        : 'Belum ada printer dipilih',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.getText(
                      size: 14,
                      weight: AppTypography.semibold,
                      color: colors.foreground,
                    ),
                  ),
                  if (selected)
                    Text(
                      _mac!,
                      style: AppTypography.getText(
                        size: 12,
                        color: colors.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        AppSpacing.sm,
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ShadButton.outline(
                onPressed: _pickPrinter,
                child: Text(selected ? 'Ganti Printer' : 'Pilih Printer'),
              ),
            ),
            Expanded(
              child: ShadButton.outline(
                enabled: selected && !_testing,
                onPressed: _testPrint,
                child: Text(_testing ? 'Mencetak...' : 'Tes Cetak'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _paperOption(int mm) {
    final colors = ShadTheme.of(context).colorScheme;
    final selected = _paperMm == mm;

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
            _paperMm = mm;
            _columns = null;
          }),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                '$mm mm',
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
    final s = _current();
    final lines = ReceiptBuilder.build(_sample(), s, _store);

    const base = 11.0;
    TextStyle style({bool bold = false, bool large = false}) => TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Courier New', 'Courier', 'RobotoMono'],
      fontSize: large ? base * 2 : base, // nama toko tampil 2x lebih besar
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      height: 1.3,
      color: colors.foreground,
    );

    // Lebar kertas = lebar sekian karakter pada font yang sama
    final painter = TextPainter(
      text: TextSpan(text: '0' * s.chars, style: style()),
      textDirection: TextDirection.ltr,
    )..layout();
    final paperWidth = painter.width.ceilToDouble() + 10;
    painter.dispose();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: paperWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in lines)
                _previewLine(line, style(bold: line.bold, large: line.large)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewLine(ReceiptLine line, TextStyle style) {
    final isRule =
        line.text.isNotEmpty && line.text.replaceAll('-', '').isEmpty;
    if (isRule) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Divider(height: 1, color: style.color),
      );
    }

    return Text(
      line.text,
      softWrap: false,
      textScaler: TextScaler.noScaling,
      textAlign: switch (line.align) {
        ReceiptAlign.left => TextAlign.left,
        ReceiptAlign.center => TextAlign.center,
        ReceiptAlign.right => TextAlign.right,
      },
      style: style,
    );
  }

  Widget _widthControl() {
    final colors = ShadTheme.of(context).colorScheme;
    final chars = _current().chars;
    final auto = _columns == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ShadIconButton.outline(
              icon: const Icon(LucideIcons.minus, size: 18),
              onPressed: chars > 20
                  ? () => setState(() => _columns = chars - 1)
                  : null,
            ),
            Expanded(
              child: Center(
                child: Text(
                  auto ? '$chars (otomatis)' : '$chars',
                  style: AppTypography.getText(
                    size: 16,
                    weight: AppTypography.bold,
                    color: colors.foreground,
                  ),
                ),
              ),
            ),
            ShadIconButton.outline(
              icon: const Icon(LucideIcons.plus, size: 18),
              onPressed: chars < 64
                  ? () => setState(() => _columns = chars + 1)
                  : null,
            ),
          ],
        ),
        AppSpacing.xs,
        Text(
          'Kalau harga di kanan terpotong, kurangi angkanya. Tekan Cetak '
          'Kalibrasi untuk mencari angka yang pas.',
          style: AppTypography.getText(size: 12, color: colors.mutedForeground),
        ),
        AppSpacing.sm,
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ShadButton.outline(
                enabled: _mac != null && !_testing,
                onPressed: _calibrate,
                child: const Text('Cetak Kalibrasi'),
              ),
            ),
            if (!auto)
              Expanded(
                child: ShadButton.ghost(
                  onPressed: () => setState(() => _columns = null),
                  child: const Text('Otomatis'),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
