import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(SupabaseService.client);
});

enum AuthStatus {
  uninitialized,
  authenticated,
  unauthenticated,
}

class AuthStateNotifier extends StateNotifier<AsyncValue<User?>> {
  final AuthRepository _repository;
  StreamSubscription<AuthState>? _subscription;

  AuthStateNotifier(this._repository) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    // Read immediate current session
    final user = _repository.currentUser;
    state = AsyncValue.data(user);

    // Subscribe to auth state updates
    _subscription = _repository.authStateChanges.listen(
      (data) {
        state = AsyncValue.data(data.session?.user);
      },
      onError: (err, stack) {
        state = AsyncValue.error(err, stack);
      },
    );
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      await _repository.signInWithEmail(email: email, password: password);
    } catch (e, stack) {
      if (e is AuthException) {
        debugPrint('Login AuthException: statusCode=${e.statusCode}, message=${e.message}');
      } else {
        debugPrint('Login error: $e');
      }
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String username,
    required String fullName,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.signUpWithEmail(
        email: email,
        password: password,
        username: username,
        fullName: fullName,
      );
      // Set state to current user (may be null if email confirmation is required)
      state = AsyncValue.data(_repository.currentUser);
    } catch (e, stack) {
      if (e is AuthException) {
        debugPrint('Register AuthException: statusCode=${e.statusCode}, message=${e.message}');
      } else {
        debugPrint('Register error: $e');
      }
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> loginWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final success = await _repository.signInWithGoogle();
      if (!success) {
        state = AsyncValue.data(_repository.currentUser);
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> logout() async {
    state = const AsyncValue.loading();
    try {
      // Set presence status to offline prior to logout
      final user = _repository.currentUser;
      if (user != null) {
        await SupabaseService.client
            .from('profiles')
            .update({'is_online': false, 'activity_status': 'signed_out'})
            .eq('id', user.id);
      }
      await _repository.signOut();
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> resetPassword(String email) async {
    await _repository.sendPasswordResetEmail(email: email);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthStateNotifier, AsyncValue<User?>>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthStateNotifier(repo);
});
