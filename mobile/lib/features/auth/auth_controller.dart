import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/providers.dart';
import 'data/user_model.dart';

/// Current signed-in user. null = guest.
/// Loaded from storage at startup.
class AuthState {
  final UserModel? user;
  final bool loading;
  final String? error;
  const AuthState({this.user, this.loading = false, this.error});

  AuthState copyWith({UserModel? user, bool? loading, String? error}) =>
      AuthState(
        user: user ?? this.user,
        loading: loading ?? this.loading,
        error: error,
      );

  bool get isLoggedIn => user != null;
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._ref) : super(const AuthState()) {
    _hydrate();
  }
  final Ref _ref;

  Future<void> _hydrate() async {
    final storage = _ref.read(authStorageProvider);
    if (!storage.isLoggedIn) return;
    state = state.copyWith(loading: true);
    try {
      final me = await _ref.read(authRepoProvider).me();
      state = AuthState(user: me);
    } catch (_) {
      state = const AuthState(); // bad token → sign out silently
      await storage.clear();
    }
  }

  Future<void> login(String phone, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final session =
          await _ref.read(authRepoProvider).login(phone: phone, password: password);
      state = AuthState(user: session.user);
    } catch (e) {
      state = state.copyWith(loading: false, error: _msg(e));
      rethrow;
    }
  }

  /// Returns the dev-mode OTP. In production this will be empty.
  Future<String?> register({
    required String phone,
    required String name,
    required String password,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final res = await _ref.read(authRepoProvider).register(
            phone: phone,
            name: name,
            password: password,
          );
      state = state.copyWith(loading: false);
      return res['otp'] as String?;
    } catch (e) {
      state = state.copyWith(loading: false, error: _msg(e));
      rethrow;
    }
  }

  Future<void> verifyOtp(String phone, String code) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final session =
          await _ref.read(authRepoProvider).verifyOtp(phone: phone, code: code);
      state = AuthState(user: session.user);
    } catch (e) {
      state = state.copyWith(loading: false, error: _msg(e));
      rethrow;
    }
  }

  Future<void> logout() async {
    await _ref.read(authRepoProvider).logout();
    state = const AuthState();
  }

  String _msg(Object e) => e.toString().replaceAll('ApiException', '').trim();
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(ref),
);
