import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';

class ForgotPassword extends StatelessWidget {
  const ForgotPassword({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Kata Sandi')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/cash.svg',
              width: 100,
              height: 100,
              semanticsLabel: 'Cash Logo',
            ),
            AppSpacing.lg,
            ShadCard(
              width: 350,
              title: Text('Lupa Password?', style: theme.textTheme.h4),
              description: Text(
                'Masuk alamat email yang terdaftar di Akun/nWarunika Anda. Kami akan mengirimkan OTP untuk/nmengatur ulang kata sandi.',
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
                    leading: const Icon(Icons.send_sharp),
                    onPressed: () => context.push("/otp"),
                    child: const Text('Kirim OTP'),
                  ),
                ],
              ),

              child: Padding(
                padding: EdgeInsetsGeometry.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Email",
                          style: AppTypography.getText(
                            size: 13,
                            weight: AppTypography.regular,
                            color: colors.foreground,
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
                    ),

                    AppSpacing.sm,

                    const ShadInput(
                      placeholder: Text('Masukkan Email Anda'),
                      leading: Icon(Icons.mail_outline),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
