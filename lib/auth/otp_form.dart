import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';

class OtpForm extends StatelessWidget {
  const OtpForm({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi OTP')),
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
              title: Text(
                'Masukkan Kode Verifikasi',
                style: theme.textTheme.h4,
              ),
              description: Text(
                'Kami telah mengirimkan kode OTP ke alamat email example@mail.com',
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
                    onPressed: () {},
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
                    ShadInputOTPFormField(
                      id: 'otp',
                      maxLength: 6,
                      validator: (v) {
                        if (v.contains(' ')) {
                          return 'Masukkan seluruh kode OTP';
                        }
                        return null;
                      },
                      children: const [
                        ShadInputOTPGroup(
                          children: [
                            ShadInputOTPSlot(),
                            ShadInputOTPSlot(),
                            ShadInputOTPSlot(),
                          ],
                        ),
                        Icon(size: 24, LucideIcons.dot),
                        ShadInputOTPGroup(
                          children: [
                            ShadInputOTPSlot(),
                            ShadInputOTPSlot(),
                            ShadInputOTPSlot(),
                          ],
                        ),
                      ],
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
