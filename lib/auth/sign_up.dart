import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/components/password_input.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';

class SignUp extends StatelessWidget {
  const SignUp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isSmallScreen = constraints.maxHeight < 700;

          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: isSmallScreen ? 8 : 24,
                    horizontal: 16,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/cash.svg',
                        width: isSmallScreen ? 55 : 80,
                        height: isSmallScreen ? 55 : 80,
                      ),

                      SizedBox(height: isSmallScreen ? 6 : 12),

                      Text(
                        'Daftar Akun Baru',
                        style: AppTypography.getText(
                          size: 24,
                          weight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),

                      Text(
                        'Mulai Kelola kasir dan penjualan bisnismu secara\n'
                        'gratis dengan sinkronisasi cloud realtime',
                        textAlign: TextAlign.center,
                        style: AppTypography.getText(
                          size: 12,
                          weight: FontWeight.normal,
                          color: colors.foreground,
                        ),
                      ),

                      AppSpacing.lg,

                      // SIGN UP CARD
                      ShadCard(
                        width: 350,
                        footer: Column(
                          children: [
                            ShadButton(
                              width: double.infinity,
                              leading: const Icon(Icons.send_sharp),
                              onPressed: () {},
                              child: const Text('Daftar Toko Sekarang'),
                            ),

                            AppSpacing.sm,

                            Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: colors.border,
                                    thickness: 1,
                                    endIndent: 10,
                                  ),
                                ),

                                Text(
                                  'Atau Daftar Instan',
                                  style: AppTypography.getText(
                                    size: 12,
                                    weight: AppTypography.light,
                                    color: colors.mutedForeground,
                                  ),
                                ),

                                Expanded(
                                  child: Divider(
                                    color: colors.border,
                                    thickness: 1,
                                    indent: 10,
                                  ),
                                ),
                              ],
                            ),

                            AppSpacing.sm,

                            ShadButton.secondary(
                              width: double.infinity,
                              leading: const Icon(Icons.g_mobiledata),
                              onPressed: () {},
                              child: const Text('Daftar dengan Akun Google'),
                            ),

                            AppSpacing.xl,

                            Text(
                              'Sudah punya akun toko?',
                              style: AppTypography.getText(
                                size: 12,
                                weight: AppTypography.regular,
                                color: colors.mutedForeground,
                              ),
                            ),

                            ShadButton.link(
                              onPressed: () => context.go('/sign-in'),
                              child: Text(
                                'Masuk disini',
                                style: AppTypography.getText(
                                  size: 12,
                                  weight: AppTypography.bold,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // FORM INPUT
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // NAMA LENGKAP
                              _buildLabel('Nama Lengkap', colors.foreground),

                              AppSpacing.sm,

                              const ShadInput(
                                placeholder: Text('Nama Lengkap Pengguna'),
                                leading: Icon(Icons.person_outline),
                              ),

                              AppSpacing.md,

                              // EMAIL
                              _buildLabel('Email', colors.foreground),

                              AppSpacing.sm,

                              const ShadInput(
                                placeholder: Text('example@mail.test'),
                                leading: Icon(Icons.mail_outline),
                              ),

                              AppSpacing.md,

                              // PASSWORD
                              _buildLabel('Password', colors.foreground),

                              AppSpacing.sm,

                              const PasswordInput(placeholder: '********'),

                              AppSpacing.md,

                              // KONFIRMASI PASSWORD
                              _buildLabel(
                                'Konfirmasi Password',
                                colors.foreground,
                              ),

                              AppSpacing.sm,

                              const PasswordInput(placeholder: '********'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLabel(String label, Color color) {
    return Row(
      children: [
        Text(
          label,
          style: AppTypography.getText(
            size: 13,
            weight: AppTypography.regular,
            color: color,
          ),
        ),
        Text(
          ' *',
          style: AppTypography.getText(
            size: 12,
            weight: AppTypography.bold,
            color: const Color(0xFFDC2626),
          ),
        ),
      ],
    );
  }
}
