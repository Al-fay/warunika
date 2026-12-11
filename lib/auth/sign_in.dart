import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:warunika/components/password_input.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/theme/app_theme.dart';

class SignIn extends StatefulWidget {
  const SignIn({super.key});

  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  late final ShadPopoverController _themeController = ShadPopoverController();

  final _formKey = GlobalKey<ShadFormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _themeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final colors = theme.colorScheme;

    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/cash.svg',
                  width: 100,
                  height: 100,
                  semanticsLabel: 'Cash Logo',
                ),

                AppSpacing.md,

                Text(
                  'Warunika',
                  style: AppTypography.getText(
                    size: 24,
                    weight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),

                Text(
                  'Solusi Kasir Digital Modern & Cepat',
                  style: AppTypography.getText(
                    size: 12,
                    weight: FontWeight.normal,
                    color: colors.foreground,
                  ),
                ),

                AppSpacing.lg,

                ShadCard(
                  width: 350,
                  title: Text(
                    'Selamat Datang Kembali',
                    style: theme.textTheme.h4,
                  ),
                  description: Text(
                    'Masuk dengan email akun Anda',
                    style: AppTypography.getText(
                      size: 12,
                      weight: AppTypography.regular,
                      color: colors.mutedForeground,
                    ),
                  ),

                  footer: Column(
                    children: [
                      ShadButton(
                        width: double.infinity,
                        leading: const Icon(Icons.send),
                        onPressed: () {
                          if (_formKey.currentState!.saveAndValidate()) {
                            context.go('/main');
                          }
                        },
                        child: const Text('Login'),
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
                            'Atau Masuk Dengan',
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
                        child: Text(
                          'Lanjutkan dengan Akun Google',
                          style: AppTypography.getText(
                            size: 12,
                            weight: AppTypography.regular,
                            color: colors.foreground,
                          ),
                        ),
                      ),

                      AppSpacing.sm,

                      ShadButton.outline(
                        width: double.infinity,
                        leading: const Icon(Icons.lock_open_outlined),
                        onPressed: () {},
                        child: Text(
                          'Lanjutkan dengan tanpa Password',
                          style: AppTypography.getText(
                            size: 12,
                            weight: AppTypography.regular,
                            color: colors.foreground,
                          ),
                        ),
                      ),

                      AppSpacing.xl,

                      Text(
                        'Belum punya akun toko?',
                        style: AppTypography.getText(
                          size: 12,
                          weight: AppTypography.regular,
                          color: colors.mutedForeground,
                        ),
                      ),

                      ShadButton.link(
                        onPressed: () => context.push('/sign-up'),
                        child: Text(
                          'Daftar Toko Baru Gratis',
                          style: AppTypography.getText(
                            size: 12,
                            weight: AppTypography.bold,
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  child: ShadForm(
                    key: _formKey,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Email',
                            style: AppTypography.getText(
                              size: 13,
                              weight: AppTypography.regular,
                              color: colors.foreground,
                            ),
                          ),

                          AppSpacing.lg,

                          ShadInputFormField(
                            controller: _emailController,
                            placeholder: const Text('example@mail.com'),
                            leading: const Icon(Icons.mail_outline),
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              final email = value.trim();

                              if (email.isEmpty) {
                                return 'Email wajib diisi.';
                              }

                              final emailRegex = RegExp(
                                r'^[\w.+-]+@[\w-]+\.[\w.-]+$',
                              );

                              if (!emailRegex.hasMatch(email)) {
                                return 'Format email tidak valid.';
                              }

                              return null;
                            },
                          ),

                          AppSpacing.md,

                          Text(
                            'Password',
                            style: AppTypography.getText(
                              size: 13,
                              weight: AppTypography.regular,
                              color: colors.foreground,
                            ),
                          ),

                          AppSpacing.lg,

                          PasswordInput(
                            controller: _passwordController,
                            placeholder: 'Masukkan password',
                          ),

                          AppSpacing.xs,

                          Align(
                            alignment: Alignment.centerRight,
                            child: ShadButton.link(
                              onPressed: () => context.push('/forgot-password'),
                              child: Text(
                                'Lupa Kata Sandi?',
                                style: AppTypography.getText(
                                  size: 12,
                                  weight: AppTypography.bold,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        Positioned(
          top: 16,
          right: 20,
          child: SafeArea(
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: appThemeMode,
              builder: (context, mode, child) {
                return ShadPopover(
                  controller: _themeController,

                  anchor: const ShadAnchorAuto(
                    targetAnchor: Alignment.centerLeft,
                    followerAnchor: Alignment.centerRight,
                    offset: Offset(-80, 100),
                  ),

                  popover: (context) {
                    return SizedBox(
                      width: 118,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ShadButton.ghost(
                              width: double.infinity,
                              leading: const Icon(
                                Icons.settings_suggest_outlined,
                              ),
                              onPressed: () {
                                appThemeMode.value = ThemeMode.system;
                                _themeController.hide();
                              },
                              child: const Text('System'),
                            ),
                            ShadButton.ghost(
                              width: double.infinity,
                              leading: const Icon(Icons.light_mode_outlined),
                              onPressed: () {
                                appThemeMode.value = ThemeMode.light;
                                _themeController.hide();
                              },
                              child: const Text('Light'),
                            ),
                            ShadButton.ghost(
                              width: double.infinity,
                              leading: const Icon(Icons.dark_mode_outlined),
                              onPressed: () {
                                appThemeMode.value = ThemeMode.dark;
                                _themeController.hide();
                              },
                              child: const Text('Dark'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: ShadButton.ghost(
                    onPressed: _themeController.toggle,
                    child: Icon(switch (mode) {
                      ThemeMode.system => Icons.settings_suggest_outlined,
                      ThemeMode.light => Icons.light_mode_outlined,
                      ThemeMode.dark => Icons.dark_mode_outlined,
                    }, size: 22),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
