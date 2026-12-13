import 'package:material_ui/material_ui.dart';
import 'package:warunika/core/widgets/global_app_bar.dart';

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GlobalAppBar(title: 'Pengaturan', showLogo: false),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [Text("Halaman Setting")],
        ),
      ),
    );
  }
}
