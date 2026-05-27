import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationsRepository {
  final SupabaseClient _client;

  NotificationsRepository(this._client);

  String get currentUserId => _client.auth.currentUser!.id;

  /// Fetches in-app alerts sent to the current user
  Future<List<Map<String, dynamic>>> getNotifications() async {
    final response = await _client
        .from('notifications')
        .select('*, sender_profile:profiles!notifications_sender_id_fkey(*)')
        .eq('receiver_id', currentUserId)
        .order('created_at', ascending: false)
        .limit(50);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Marks a specific notification as read
  Future<void> markAsRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'read': true})
        .eq('id', notificationId);
  }

  /// Dismisses / Deletes a specific notification
  Future<void> deleteNotification(String notificationId) async {
    await _client.from('notifications').delete().eq('id', notificationId);
  }
}
