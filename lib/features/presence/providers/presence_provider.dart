import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/supabase_service.dart';
import '../data/presence_repository.dart';

final presenceRepositoryProvider = Provider<PresenceRepository>((ref) {
  return PresenceRepository(SupabaseService.client);
});

final activityLogsProvider = FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>((ref, userId) async {
  final repo = ref.watch(presenceRepositoryProvider);
  return await repo.getActivityLogs(userId);
});
