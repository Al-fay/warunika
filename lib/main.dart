import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/route/app_router.dart';
import 'package:warunika/core/theme/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, themeMode, child) {
        return ShadApp.custom(
          themeMode: themeMode,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          appBuilder: (context) {
            return CupertinoApp.router(
              theme: CupertinoTheme.of(context),
              routerConfig: appRouter,
              debugShowCheckedModeBanner: false,
              localizationsDelegates: const [
                GlobalShadLocalizations.delegate,
                DefaultMaterialLocalizations.delegate,
                DefaultCupertinoLocalizations.delegate,
                DefaultWidgetsLocalizations.delegate,
              ],
              builder: (context, child) {
                return ShadAppBuilder(child: child!);
              },
            );
          },
        );
      },
    );
  }
}
