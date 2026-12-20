import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_typography.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Ganti ke logo kamu. Berlaku untuk .svg maupun .png
  static const _logoAsset = 'assets/cash.svg';

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  // Satu controller, tiga tahap. Interval menentukan kapan tiap tahap berjalan
  // (0.0 = awal, 1.0 = akhir)
  late final Animation<double> _reveal = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.45, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _logo = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.25, 0.7, curve: Curves.easeOutBack),
  );
  late final Animation<double> _text = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.6, 0.85, curve: Curves.easeOut),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return; // didChangeDependencies bisa terpanggil berulang
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      // Pengguna mematikan animasi di HP: tampilkan hasil akhir saja
      _controller.value = 1;
      Future.delayed(const Duration(milliseconds: 700), _next);
    } else {
      _controller.forward().whenComplete(
        () => Future.delayed(const Duration(milliseconds: 350), _next),
      );
    }
  }

  void _next() {
    if (!mounted) return;
    // TODO: kalau nanti ada sesi login, arahkan ke '/main' bila sudah masuk
    context.go('/sign-in');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Ikon status bar putih di atas warna primary
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colors.background,
        body: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => ClipPath(
            clipper: _CircleRevealClipper(_reveal.value),
            child: SizedBox.expand(
              child: ColoredBox(
                color: colors.primary,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _logoBadge(),
                      const SizedBox(height: 28),
                      _title(colors),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _logoBadge() {
    // easeOutBack melewati 1.0 sedikit (efek membal), jadi opacity dijepit
    final t = _logo.value;

    return Opacity(
      opacity: t.clamp(0.0, 1.0).toDouble(),
      child: Transform.scale(
        scale: 0.3 + 0.7 * t,
        child: Container(
          width: 136,
          height: 136,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: _logoImage(),
        ),
      ),
    );
  }

  Widget _logoImage() {
    return _logoAsset.endsWith('.svg')
        ? SvgPicture.asset(
            _logoAsset,
            width: 80,
            height: 80,
            semanticsLabel: 'Logo Warunika',
          )
        : Image.asset(
            _logoAsset,
            width: 80,
            height: 80,
            semanticLabel: 'Logo Warunika',
          );
  }

  Widget _title(ShadColorScheme colors) {
    final t = _text.value;

    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, 16 * (1 - t)), // naik pelan sambil muncul
        child: Column(
          children: [
            Text(
              'Warunika',
              style: AppTypography.getText(
                size: 28,
                weight: AppTypography.bold,
                color: colors.primaryForeground,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Solusi Kasir Digital Modern & Cepat',
              style: AppTypography.getText(
                size: 12,
                color: colors.primaryForeground.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleRevealClipper extends CustomClipper<Path> {
  const _CircleRevealClipper(this.fraction);

  final double fraction; // 0 = titik kecil, 1 = menutup seluruh layar

  @override
  Path getClip(Size size) {
    // Jarak dari tengah ke sudut = radius minimum agar lingkaran menutup layar
    final maxRadius = Offset(size.width, size.height).distance / 2;

    return Path()..addOval(
      Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: maxRadius * fraction,
      ),
    );
  }

  @override
  bool shouldReclip(_CircleRevealClipper old) => old.fraction != fraction;
}
