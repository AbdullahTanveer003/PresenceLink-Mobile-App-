import 'package:supabase_flutter/supabase_flutter.dart';

class PresenceRepository {
  final SupabaseClient _client;

  PresenceRepository(this._client);

  /// Fetches historical activity logs for a connected user
  Future<List<Map<String, dynamic>>> getActivityLogs(String userId) async {
    final response = await _client
        .from('activity_logs')
        .select('*')
        .eq('user_id', userId)
        .order('timestamp', ascending: false)
        .limit(40);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Sends a direct check-in notification to another user
  Future<void> sendCheckInNudge(String otherUserId) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) return;

    // Get current user details to personalize the alert
    final profile = await _client
        .from('profiles')
        .select('full_name')
        .eq('id', currentUser.id)
        .single();

    final senderName = profile['full_name'] ?? 'A connection';

    await _client.from('notifications').insert({
      'receiver_id': otherUserId,
      'sender_id': currentUser.id,
      'type': 'emergency', // Treated as high priority nudge
      'title': 'Nudge Alert',
      'body': '$senderName is checking in on you. Send an update!',
    });
  }
}
