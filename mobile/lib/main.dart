import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api/providers.dart';
import 'core/app/settings_provider.dart';
import 'core/theme/app_theme.dart';
import 'app_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      // Device preview is handy in dev (web / desktop) — it wraps the app in
      // an iPhone/Android frame with a floating controls panel. Disabled in
      // release builds so production users don't see the frame.
      child: DevicePreview(
        enabled: !kReleaseMode,
        builder: (_) => const IdilsanApp(),
      ),
    ),
  );
}

class IdilsanApp extends ConsumerWidget {
  const IdilsanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'IDILSAN',
      debugShowCheckedModeBanner: false,
      // Device preview hooks — provide a locale, media query, and builder.
      useInheritedMediaQuery: true,
      locale: DevicePreview.locale(context) ?? settings.locale,
      builder: DevicePreview.appBuilder,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      supportedLocales: const [Locale('en'), Locale('so')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeResolutionCallback: (locale, supported) {
        if (locale == null) return const Locale('en');
        for (final s in supported) {
          if (s.languageCode == locale.languageCode) return s;
        }
        return const Locale('en');
      },
      home: const AppShell(),
    );
  }
}
