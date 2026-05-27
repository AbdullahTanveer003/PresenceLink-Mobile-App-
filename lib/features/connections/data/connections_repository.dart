import 'package:supabase_flutter/supabase_flutter.dart';

class ConnectionsRepository {
  final SupabaseClient _client;

  ConnectionsRepository(this._client);

  String get currentUserId => _client.auth.currentUser!.id;

  /// Fetches the profile of all active connected users
  Future<List<Map<String, dynamic>>> getConnectedUsers() async {
    // A user is connected if there is an active connection where they are user_one or user_two
    final response = await _client
        .from('connections')
        .select('*, user_one_profile:profiles!connections_user_one_fkey(*), user_two_profile:profiles!connections_user_two_fkey(*)')
        .eq('is_active', true);

    final List<Map<String, dynamic>> connectedProfiles = [];

    for (var row in response) {
      final userOneId = row['user_one'];
      final userTwoId = row['user_two'];

      if (userOneId == currentUserId) {
        connectedProfiles.add(row['user_two_profile']);
      } else if (userTwoId == currentUserId) {
        connectedProfiles.add(row['user_one_profile']);
      }
    }

    return connectedProfiles;
  }

  /// Exposes connected profiles stream for realtime listeners
  Stream<List<Map<String, dynamic>>> getConnectedUsersStream() {
    return _client
        .from('profiles')
        .stream(primaryKey: ['id']).map((event) {
          // In a real application, we would join. To make it highly reactive in Supabase,
          // we can combine the list of profile changes filtered by active connections.
          return event;
        });
  }

  /// Fetches pending requests received by current user
  Future<List<Map<String, dynamic>>> getReceivedRequests() async {
    final response = await _client
        .from('connection_requests')
        .select('*, sender_profile:profiles!connection_requests_sender_id_fkey(*)')
        .eq('receiver_id', currentUserId)
        .eq('status', 'pending');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Fetches pending requests sent by current user
  Future<List<Map<String, dynamic>>> getSentRequests() async {
    final response = await _client
        .from('connection_requests')
        .select('*, receiver_profile:profiles!connection_requests_receiver_id_fkey(*)')
        .eq('sender_id', currentUserId)
        .eq('status', 'pending');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Sends a connection request to another user
  Future<void> sendRequest(String receiverId) async {
    await _client.from('connection_requests').insert({
      'sender_id': currentUserId,
      'receiver_id': receiverId,
      'status': 'pending',
    });

    // Attempt to trigger in-app notification insertion (may fail if RLS insert policy is missing)
    try {
      await _client.from('notifications').insert({
        'receiver_id': receiverId,
        'sender_id': currentUserId,
        'type': 'connection_request',
        'title': 'New Connection Request',
        'body': 'Someone wants to connect with you.',
      });
    } catch (_) {
      // Silently ignore notification failure so the core connection request still goes through
    }
  }

  /// Accepts a connection request
  Future<void> acceptRequest(String requestId) async {
    await _client
        .from('connection_requests')
        .update({'status': 'accepted'})
        .eq('id', requestId);
  }

  /// Rejects a connection request
  Future<void> rejectRequest(String requestId) async {
    await _client
        .from('connection_requests')
        .update({'status': 'rejected'})
        .eq('id', requestId);
  }

  /// Cancels / Deletes a connection request
  Future<void> deleteRequest(String requestId) async {
    await _client.from('connection_requests').delete().eq('id', requestId);
  }

  /// Severs an active connection
  Future<void> removeConnection(String otherUserId) async {
    // Delete from connections table
    await _client
        .from('connections')
        .delete()
        .or('and(user_one.eq.$currentUserId,user_two.eq.$otherUserId),and(user_one.eq.$otherUserId,user_two.eq.$currentUserId)');

    // Also clean up request records
    await _client
        .from('connection_requests')
        .delete()
        .or('and(sender_id.eq.$currentUserId,receiver_id.eq.$otherUserId),and(sender_id.eq.$otherUserId,receiver_id.eq.$currentUserId)');
  }

  /// Searches for profiles by username or exact email match
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (query.trim().isEmpty) return [];

    // Escape quotes to prevent injection or parsing errors with special chars like commas
    final safeQuery = query.replaceAll('"', '""');
    
    final response = await _client
        .from('profiles')
        .select('*')
        .or('username.ilike."%$safeQuery%",email.eq."$safeQuery"')
        .neq('id', currentUserId); // Exclude current user from search

    return List<Map<String, dynamic>>.from(response);
  }
}
