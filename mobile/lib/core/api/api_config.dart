import 'package:flutter/foundation.dart';

/// Base URL resolution:
///   - Flutter web (localhost in browser) → http://localhost:3000
///   - Android emulator                   → http://10.0.2.2:3000
///   - iOS simulator                      → http://localhost:3000
///   - Physical device                    → override with --dart-define=API_URL=http://<LAN-IP>:3000
class ApiConfig {
  ApiConfig._();

  static const _override = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://localhost:3000';
    // defaultTargetPlatform works at runtime on native
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:3000';
      default:
        return 'http://localhost:3000';
    }
  }

  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 20);
}
