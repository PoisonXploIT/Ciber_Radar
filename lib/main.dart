
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'main_screen.dart';
import 'ui/theme.dart';

import 'services/oui_service.dart';

// ── Evil Crow RF module ──
import 'rf/l10n/app_localizations.dart';
import 'rf/providers/ble_provider.dart';
import 'rf/providers/log_provider.dart';
import 'rf/providers/notification_provider.dart';
import 'rf/providers/locale_provider.dart';
import 'rf/providers/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // El init de OUI no debe bloquear el arranque nunca (timeout + fallback)
  try {
    await OuiService.init().timeout(const Duration(seconds: 8));
  } catch (_) {
    // Sin OUI la app funciona igual (solo pierde el lookup de fabricantes)
  }
  runApp(const CiberRadarApp());
}

class CiberRadarApp extends StatelessWidget {
  const CiberRadarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ── RF module providers ──
        ChangeNotifierProvider(create: (context) => LocaleProvider()),
        ChangeNotifierProvider(create: (context) => BleProvider()),
        ChangeNotifierProvider(create: (context) => LogProvider()),
        ChangeNotifierProvider(create: (context) => NotificationProvider()),
        ChangeNotifierProvider(create: (context) => SettingsProvider()),
      ],
      child: MaterialApp(
        title: 'CiberRadar RF',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.themeData,
        // RF module localization (en/ru)
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
          Locale('ru'),
        ],
        home: const MainScreen(),
      ),
    );
  }
}
