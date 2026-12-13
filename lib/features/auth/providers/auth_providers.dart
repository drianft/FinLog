import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  const SupabaseConfig._();

  static const String rawApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Extracts `https://<ref>.supabase.co` even if `API_BASE_URL` contains
  /// `/rest/v1`, `/auth/v1`, `/storage/v1`, or `/functions/v1/parse-finance`.
  static String get projectUrl {
    final trimmed = rawApiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return '';
    final subpathMatch = RegExp(
      r'/(rest|auth|storage|functions|realtime)/v1(?:/.*)?$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (subpathMatch != null && subpathMatch.start > 0) {
      return trimmed.substring(0, subpathMatch.start);
    }
    return trimmed;
  }

  static bool get isConfigured =>
      projectUrl.isNotEmpty && anonKey.trim().isNotEmpty;
}

/// Set to `true` in `main.dart` only after `Supabase.initialize` succeeds.
final supabaseInitializedProvider = Provider<bool>((ref) => false);

final authSessionProvider = StreamProvider<Session?>((ref) async* {
  final initialized = ref.watch(supabaseInitializedProvider);
  if (!initialized) {
    yield null;
    return;
  }

  final auth = Supabase.instance.client.auth;
  yield auth.currentSession;
  await for (final authState in auth.onAuthStateChange) {
    yield authState.session;
  }
});

final currentUserProvider = Provider<User?>((ref) {
  final initialized = ref.watch(supabaseInitializedProvider);
  if (!initialized) return null;

  final sessionAsync = ref.watch(authSessionProvider);
  return sessionAsync.value?.user ?? Supabase.instance.client.auth.currentUser;
});

class AuthActionResult {
  const AuthActionResult({
    this.errorMessage,
    this.infoMessage,
  });

  final String? errorMessage;
  final String? infoMessage;

  bool get isSuccess => errorMessage == null;
}

class AuthController {
  const AuthController(this._ref);

  final Ref _ref;

  Future<AuthActionResult> signIn({
    required String email,
    required String password,
  }) async {
    if (!_ref.read(supabaseInitializedProvider)) {
      return const AuthActionResult(
        errorMessage: 'Konfigurasi Supabase belum aktif.',
      );
    }
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return const AuthActionResult();
    } on AuthException catch (e) {
      return AuthActionResult(errorMessage: _translateAuthError(e.message));
    } catch (_) {
      return const AuthActionResult(
        errorMessage: 'Gagal masuk. Periksa koneksi internet kamu lalu coba lagi.',
      );
    }
  }

  Future<AuthActionResult> signUp({
    required String email,
    required String password,
  }) async {
    if (!_ref.read(supabaseInitializedProvider)) {
      return const AuthActionResult(
        errorMessage: 'Konfigurasi Supabase belum aktif.',
      );
    }
    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      if (res.session == null) {
        return const AuthActionResult(
          infoMessage:
              'Pendaftaran berhasil! Cek inbox email kamu untuk konfirmasi akun, lalu silakan masuk.',
        );
      }
      return const AuthActionResult();
    } on AuthException catch (e) {
      return AuthActionResult(errorMessage: _translateAuthError(e.message));
    } catch (_) {
      return const AuthActionResult(
        errorMessage:
            'Gagal mendaftar. Periksa koneksi internet kamu lalu coba lagi.',
      );
    }
  }

  Future<void> signOut() async {
    if (!_ref.read(supabaseInitializedProvider)) return;
    await Supabase.instance.client.auth.signOut();
  }

  String _translateAuthError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek inbox/spam kamu terlebih dahulu.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already been registered')) {
      return 'Email sudah terdaftar. Silakan masuk dengan akun tersebut.';
    }
    if (lower.contains('password should be at least')) {
      return 'Kata sandi minimal 6 karakter.';
    }
    if (lower.contains('invalid email') || lower.contains('unable to validate email')) {
      return 'Format email tidak valid.';
    }
    return raw;
  }
}

final authControllerProvider = Provider<AuthController>(AuthController.new);
