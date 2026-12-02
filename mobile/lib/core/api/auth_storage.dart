import 'package:shared_preferences/shared_preferences.dart';

/// Persistent storage for access + refresh tokens + current user id.
/// Uses shared_preferences for simplicity; migrate to flutter_secure_storage
/// before production.
class AuthStorage {
  AuthStorage(this._prefs);
  final SharedPreferences _prefs;

  static const _kAccess = 'auth.accessToken';
  static const _kRefresh = 'auth.refreshToken';
  static const _kUserId = 'auth.userId';
  static const _kPhone = 'auth.phone';
  static const _kRole = 'auth.role';

  String? get accessToken => _prefs.getString(_kAccess);
  String? get refreshToken => _prefs.getString(_kRefresh);
  String? get userId => _prefs.getString(_kUserId);
  String? get phone => _prefs.getString(_kPhone);
  String? get role => _prefs.getString(_kRole);
  bool get isLoggedIn => (accessToken ?? '').isNotEmpty;

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String phone,
    required String role,
  }) async {
    await _prefs.setString(_kAccess, accessToken);
    await _prefs.setString(_kRefresh, refreshToken);
    await _prefs.setString(_kUserId, userId);
    await _prefs.setString(_kPhone, phone);
    await _prefs.setString(_kRole, role);
  }

  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _prefs.setString(_kAccess, accessToken);
    await _prefs.setString(_kRefresh, refreshToken);
  }

  Future<void> clear() async {
    await _prefs.remove(_kAccess);
    await _prefs.remove(_kRefresh);
    await _prefs.remove(_kUserId);
    await _prefs.remove(_kPhone);
    await _prefs.remove(_kRole);
  }
}
