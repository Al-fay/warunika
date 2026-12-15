import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/widgets/global_app_bar.dart';
import 'package:warunika/pages/product/screens/product_manage_screen.dart';
import 'package:warunika/pages/setting/widgets/menu_group.dart';
import 'package:warunika/pages/setting/widgets/profile_card.dart';

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GlobalAppBar(title: 'Pengaturan', showLogo: true),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          ProfileCard(
            name: 'Kopi Senja',
            email: 'kopisenja@tokoflow.id',
            plan: 'Paket Pro',
            onEdit: () {},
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
                icon: LucideIcons.packageCheck,
                title: 'Manajemen Stok',
                onTap: () => _soon(context, 'Manajemen Stok'),
              ),
              MenuItem(
                icon: LucideIcons.tag,
                title: 'Diskon & Promo',
                onTap: () => _soon(context, 'Diskon & Promo'),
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
                onTap: () => _soon(context, 'Metode Pembayaran'),
              ),
              MenuItem(
                icon: LucideIcons.printer,
                title: "Printer & Struk Belanja",
                subtitle: 'Terhubung · 58mm',
                subtitleColor: Colors.green.shade700,
                onTap: () => _soon(context, 'Printer & Struk'),
              ),
              MenuItem(
                icon: LucideIcons.percent,
                title: 'Pajak & Biaya Layanan',
                subtitle: 'PB1 10% · Layanan 0%',
                onTap: () => _soon(context, 'Pajak & Biaya'),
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
                icon: LucideIcons.lock,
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
