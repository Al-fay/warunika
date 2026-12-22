import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/notification_repository.dart';
import 'package:warunika/core/notifications/local_notifier.dart';
import 'package:warunika/core/route/app_router.dart';
import 'package:warunika/core/theme/app_theme.dart';
import 'package:warunika/core/utils/image_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ImageStorage.instance.init();
  await LocalNotifier.instance.init();
  unawaited(NotificationRepository().syncAllStock().catchError((Object _) {}));

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: Brightness.light,

      systemNavigationBarColor: Color(0xFF171717),
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: Colors.transparent,

      systemNavigationBarContrastEnforced: false,
    ),
  );

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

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
            return MaterialApp.router(
              themeMode: themeMode,

              // Material Light Theme
              theme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.light,
              ),

              // Material Dark Theme
              darkTheme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.dark,
              ),

              routerConfig: appRouter,
              debugShowCheckedModeBanner: false,

              localizationsDelegates: [
                GlobalShadLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],

              locale: Locale('id'),
              supportedLocales: [Locale('id'), Locale('en')],

              builder: (context, child) {
                return ShadAppBuilder(child: child ?? const SizedBox.shrink());
              },
            );
          },
        );
      },
    );
  }
}
