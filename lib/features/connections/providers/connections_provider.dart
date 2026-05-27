import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../core/services/supabase_service.dart';
import '../data/connections_repository.dart';

final connectionsRepositoryProvider = Provider<ConnectionsRepository>((ref) {
  return ConnectionsRepository(SupabaseService.client);
});

// AsyncProvider for connected users list
final connectedUsersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.watch(connectionsRepositoryProvider);
  return await repo.getConnectedUsers();
});

// AsyncProvider for incoming/received connection requests
final receivedRequestsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.watch(connectionsRepositoryProvider);
  return await repo.getReceivedRequests();
});

// AsyncProvider for sent connection requests
final sentRequestsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.watch(connectionsRepositoryProvider);
  return await repo.getSentRequests();
});

// Notifier to handle search actions
class UserSearchNotifier extends StateNotifier<AsyncValue<List<Map<String, dynamic>>>> {
  final ConnectionsRepository _repository;

  UserSearchNotifier(this._repository) : super(const AsyncValue.data([]));

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      state = const AsyncValue.data([]);
      return;
    }

    state = const AsyncValue.loading();
    try {
      final results = await _repository.searchUsers(query);
      state = AsyncValue.data(results);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final userSearchProvider = StateNotifierProvider.autoDispose<UserSearchNotifier, AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final repo = ref.watch(connectionsRepositoryProvider);
  return UserSearchNotifier(repo);
});
