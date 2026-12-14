import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/theme/app_typography.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final _controller = MobileScannerController();
  bool _found = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_found || capture.barcodes.isEmpty) return;

    final code = capture.barcodes.first.rawValue;
    if (code == null) return;

    _found = true;

    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final primary = ShadTheme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text("Scan Barcode"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: "Senter",
            onPressed: _controller.toggleTorch,
            icon: Icon(LucideIcons.flashlight),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final window = Rect.fromCenter(
            center: constraints.biggest.center(Offset.zero),
            width: constraints.maxHeight * 0.8,
            height: 180,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                scanWindow: window,
              ),
              CustomPaint(painter: _FramePainter(window, primary)),
              Positioned(
                top: window.bottom + 24,
                left: 24,
                right: 24,
                child: Text(
                  'Arahkan barcode ke dalam kotak\nScan berjalan otomatis',
                  textAlign: TextAlign.center,
                  style: AppTypography.getText(size: 14, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.window, this.color);

  final Rect window;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(window, const Radius.circular(16));

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(box),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.6),
    );

    canvas.drawRRect(
      box,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.window != window || old.color != color;
}
