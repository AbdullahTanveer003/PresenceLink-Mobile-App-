import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileRepository {
  final SupabaseClient _client;

  ProfileRepository(this._client);

  String get currentUserId => _client.auth.currentUser!.id;

  /// Fetches current user profile from DB
  Future<Map<String, dynamic>> getCurrentProfile() async {
    final response = await _client
        .from('profiles')
        .select('*')
        .eq('id', currentUserId)
        .single();
    return Map<String, dynamic>.from(response);
  }

  /// Updates profile information (Name, Bio, Phone)
  Future<void> updateProfile({
    required String fullName,
    required String bio,
    required String phone,
  }) async {
    await _client.from('profiles').update({
      'full_name': fullName,
      'bio': bio,
      'phone': phone,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', currentUserId);
  }

  /// Updates specific granular privacy parameters
  Future<void> updatePrivacySettings({
    required bool hideOnline,
    required bool hideBattery,
    required bool hideLastSeen,
    required bool hideActivity,
  }) async {
    await _client.from('profiles').update({
      'hide_online_status': hideOnline,
      'hide_battery_percentage': hideBattery,
      'hide_last_seen': hideLastSeen,
      'hide_activity_state': hideActivity,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', currentUserId);
  }

  /// Deletes the current user account safely
  Future<void> deleteAccount() async {
    // Under RLS, deleting the user profile Cascades and deletes connections.
    // Auth deletion requires admin API or standard user delete. We trigger profile cascade.
    await _client.from('profiles').delete().eq('id', currentUserId);
  }
}
