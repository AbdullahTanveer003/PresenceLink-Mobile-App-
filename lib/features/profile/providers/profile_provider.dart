import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../core/services/supabase_service.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(SupabaseService.client);
});

class ProfileNotifier extends StateNotifier<AsyncValue<Map<String, dynamic>>> {
  final ProfileRepository _repository;

  ProfileNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadProfile();
  }

  Future<void> loadProfile() async {
    state = const AsyncValue.loading();
    try {
      final profile = await _repository.getCurrentProfile();
      state = AsyncValue.data(profile);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateDetails({
    required String fullName,
    required String bio,
    required String phone,
  }) async {
    try {
      await _repository.updateProfile(fullName: fullName, bio: bio, phone: phone);
      await loadProfile(); // Reload
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updatePrivacy({
    required bool hideOnline,
    required bool hideBattery,
    required bool hideLastSeen,
    required bool hideActivity,
  }) async {
    try {
      await _repository.updatePrivacySettings(
        hideOnline: hideOnline,
        hideBattery: hideBattery,
        hideLastSeen: hideLastSeen,
        hideActivity: hideActivity,
      );
      await loadProfile(); // Reload
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteUserAccount() async {
    await _repository.deleteAccount();
  }
}

final profileProvider = StateNotifierProvider.autoDispose<ProfileNotifier, AsyncValue<Map<String, dynamic>>>((ref) {
  final repo = ref.watch(profileRepositoryProvider);
  return ProfileNotifier(repo);
});
