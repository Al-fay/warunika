import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/payment_method_repository.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/widgets/global_app_bar.dart';
import 'package:warunika/models/store_profile.dart';
import 'package:warunika/pages/product/screens/product_manage_screen.dart';
import 'package:warunika/pages/promo/screens/promo_screen.dart';
import 'package:warunika/pages/setting/screen/payment_method_screen.dart';
import 'package:warunika/pages/setting/screen/printer_settings_screen.dart';
import 'package:warunika/pages/setting/screen/tax_settings_screen.dart';
import 'package:warunika/pages/setting/widgets/menu_group.dart';
import 'package:warunika/pages/setting/widgets/profile_card.dart';
import 'package:warunika/pages/setting/widgets/store_profile_sheet.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  final _settingsRepo = SettingsRepository();
  String _taxSummary = '';
  String _printerSummary = '';
  bool _printerReady = false;
  String _methodSummary = '';

  final _methodRepo = PaymentMethodRepository();
  StoreProfile _store = const StoreProfile();

  @override
  void initState() {
    super.initState();
    _loadSummary();
    DataEvents.settings.addListener(_loadSummary);
  }

  @override
  void dispose() {
    DataEvents.settings.removeListener(_loadSummary);
    super.dispose();
  }

  Future<void> _loadSummary() async {
    try {
      final receipt = await _settingsRepo.getReceiptSettings();
      final tax = await _settingsRepo.getTaxSettings();
      final methods = await _methodRepo.getAll(onlyActive: true);
      final store = await _settingsRepo.getStoreProfile();
      if (!mounted) return;

      setState(() {
        _taxSummary = tax.summary;
        _store = store;
        _methodSummary = methods.map((m) => m.name).join(', ');
        _printerReady = receipt.hasPrinter;
        _printerSummary =
            '${receipt.printerName ?? 'Belum dipilih'} · ${receipt.paperMm}mm';
      });
    } catch (_) {
      // Ringkasan hanya hiasan, kegagalannya tidak perlu mengganggu layar
    }
  }

  String get _storeDetail =>
      [_store.email, _store.phone, _store.address].firstWhere(
        (t) => t.isNotEmpty,
        orElse: () => 'Ketuk Edit untuk melengkapi data toko',
      );

  Future<void> _editStore() async {
    final result = await showStoreProfileSheet(context, initial: _store);
    if (result == null || !mounted) return;

    try {
      await _settingsRepo.saveStoreProfile(result);
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast(
          title: const Text('Berhasil'),
          description: Text('Data ${result.name} disimpan'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Terjadi kesalahan'),
          description: const Text('Gagal menyimpan data toko'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GlobalAppBar(title: 'Pengaturan', showLogo: true),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          ProfileCard(
            name: _store.name,
            detail: _storeDetail,
            onEdit: _editStore,
          ),
          AppSpacing.lg,
          MenuGroup(
            title: 'Manajemen Toko',
            items: [
              MenuItem(
                icon: LucideIcons.package,
                title: 'Kelola Produk & Kategori',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ProductManageScreen()),
                ),
              ),
              MenuItem(
                icon: LucideIcons.tag,
                title: 'Diskon & Promo',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PromoScreen()),
                ),
              ),
            ],
          ),
          AppSpacing.lg,
          MenuGroup(
            title: 'Opersaional & Perangkat',
            items: [
              MenuItem(
                icon: LucideIcons.banknote,
                title: "Metode Pembayaran",
                subtitle: _methodSummary.isEmpty ? null : _methodSummary,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PaymentMethodScreen()),
                ),
              ),
              MenuItem(
                icon: LucideIcons.percent,
                title: 'Pajak & Biaya Layanan',
                subtitle: _taxSummary.isEmpty ? null : _taxSummary,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TaxSettingsScreen()),
                ),
              ),
              MenuItem(
                icon: LucideIcons.printer,
                title: 'Printer & Struk Belanja',
                subtitle: _printerSummary.isEmpty ? null : _printerSummary,
                subtitleColor: _printerReady ? Colors.green.shade700 : null,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PrinterSettingsScreen(),
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.lg,
          MenuGroup(
            title: 'Akun & Lainnya',
            items: [
              MenuItem(
                icon: LucideIcons.lock,
                title: "Keamanan & Kata Sandi",
                onTap: () => _soon(context, "Keamanan & Kata Sandi"),
              ),
              MenuItem(
                icon: LucideIcons.info,
                title: "Bantuan & Pusat Panduan",
                onTap: () => _soon(context, "Bantuan & Pusat Panduan"),
              ),
            ],
          ),
          AppSpacing.lg,
          ShadButton.outline(
            width: double.infinity,
            height: 48,
            backgroundColor: ShadTheme.of(context).colorScheme.primary
                .withValues(alpha: 0.06),
            foregroundColor: ShadTheme.of(context).colorScheme.primary,
            leading: Icon(LucideIcons.logOut, size: 18),
            onPressed: () => _logout(context),
            child: Text("Keluar Akun"),
          ),
          AppSpacing.md,
        ],
      ),
    );
  }

  void _soon(BuildContext context, String menu) {
    ShadToaster.of(context).show(
      ShadToast(
        title: Text(menu),
        description: Text("Halaman ini dalam pengembangan"),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showShadDialog(
      context: context,
      builder: (dialogContext) => ShadDialog.alert(
        title: Text("Keluar Akun"),
        description: const Text(
          'Kamu harus login lagi untuk memakai aplikasi.',
        ),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Batal'),
          ),
          ShadButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    // TODO: hapus token/sesi, lalu lempar ke login
    _soon(context, "Keluar Akun");
  }
}
