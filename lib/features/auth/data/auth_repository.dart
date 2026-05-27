import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  final SupabaseClient _client;

  AuthRepository(this._client);

  /// Stream of Auth State updates
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Returns current user session
  User? get currentUser => _client.auth.currentUser;

  /// Logs in with email and password
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Registers a new user with custom username and full name
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String username,
    required String fullName,
  }) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'username': username,
        'full_name': fullName,
      },
      emailRedirectTo: 'io.presencelink://login-callback',
    );
  }

  /// Sends a password reset email
  Future<void> sendPasswordResetEmail({required String email}) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  /// Sign out current user session
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Mocks Google Sign-In with standard Supabase OAuth provider flow
  Future<bool> signInWithGoogle() async {
    // Under actual implementation, requires GCP credentials setup.
    // We initiate standard Supabase OAuth flow.
    try {
      final response = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.presencelink://login-callback',
      );
      return response;
    } catch (_) {
      return false;
    }
  }
}
