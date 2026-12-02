import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted user preferences: theme mode + language.
/// Stored in shared_preferences; defaults: system + English.
class AppSettings {
  final ThemeMode themeMode;
  final Locale locale;

  const AppSettings({required this.themeMode, required this.locale});

  AppSettings copyWith({ThemeMode? themeMode, Locale? locale}) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        locale: locale ?? this.locale,
      );
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier()
      : super(const AppSettings(
          themeMode: ThemeMode.system,
          locale: Locale('en'),
        )) {
    _load();
  }

  static const _kTheme = 'app.themeMode';
  static const _kLocale = 'app.locale';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final theme = p.getString(_kTheme);
    final locale = p.getString(_kLocale);
    state = AppSettings(
      themeMode: switch (theme) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      },
      locale: Locale(locale ?? 'en'),
    );
  }

  /// Three-way toggle: system → light → dark → system ...
  Future<void> toggleTheme() async {
    final next = switch (state.themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    await setThemeMode(next);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _kTheme,
      switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
      },
    );
  }

  Future<void> setLocale(String code) async {
    state = state.copyWith(locale: Locale(code));
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLocale, code);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier();
});
