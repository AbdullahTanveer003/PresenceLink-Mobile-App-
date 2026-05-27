import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/custom_textfield.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../providers/connections_provider.dart';

class SearchUsersScreen extends ConsumerStatefulWidget {
  const SearchUsersScreen({super.key});

  @override
  ConsumerState<SearchUsersScreen> createState() => _SearchUsersScreenState();
}

class _SearchUsersScreenState extends ConsumerState<SearchUsersScreen> {
  final _searchController = TextEditingController();
  final List<String> _sendingList = []; // Track loading requests in UI

  void _onSearchChanged(String query) {
    ref.read(userSearchProvider.notifier).search(query);
  }

  Future<void> _sendRequest(String userId) async {
    setState(() {
      _sendingList.add(userId);
    });

    try {
      await ref.read(connectionsRepositoryProvider).sendRequest(userId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connection request sent!'),
          backgroundColor: AppColors.secondary,
        ),
      );
      // Refresh outgoing sent requests
      ref.invalidate(sentRequestsProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send request: ${e.toString()}'),
          backgroundColor: AppColors.lowBattery,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sendingList.remove(userId);
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchResults = ref.watch(userSearchProvider);
    final sentRequests = ref.watch(sentRequestsProvider);
    final connectedUsers = ref.watch(connectedUsersProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Find People'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: CustomTextField(
              controller: _searchController,
              labelText: 'Search username or email...',
              prefixIcon: Icons.search,
              onChanged: _onSearchChanged,
            ),
          ),
          Expanded(
            child: searchResults.when(
              data: (users) {
                if (users.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person_search_outlined,
                          size: 64,
                          color: isDark ? Colors.grey[800] : Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Type a username or email address.',
                          style: TextStyle(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: users.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final userId = user['id'] as String;
                    final isSending = _sendingList.contains(userId);

                    // Check if already connected or has pending request
                    final isAlreadyConnected = connectedUsers.value?.any((e) => e['id'] == userId) ?? false;
                    final isAlreadySentPending = sentRequests.value?.any((e) => e['receiver_id'] == userId) ?? false;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: user['avatar_url'] != null
                              ? NetworkImage(user['avatar_url'])
                              : null,
                          backgroundColor: AppColors.primary.withOpacity(0.2),
                          child: user['avatar_url'] == null
                              ? const Icon(Icons.person, color: AppColors.primary)
                              : null,
                        ),
                        title: Text(
                          user['full_name'] ?? 'User',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('@${user['username'] ?? 'username'}'),
                        trailing: isAlreadyConnected
                            ? const Text(
                                'Connected',
                                style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold),
                              )
                            : isAlreadySentPending
                                ? const Text(
                                    'Pending',
                                    style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                                  )
                                : ElevatedButton(
                                    onPressed: isSending ? null : () => _sendRequest(userId),
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(80, 36),
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                    ),
                                    child: isSending
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                                          )
                                        : const Text('Connect'),
                                  ),
                      ),
                    ).animate().fadeIn(duration: 300.ms, delay: (index * 50).ms);
                  },
                );
              },
              loading: () => ShimmerLoading.buildListSkeleton(context),
              error: (err, _) => Center(child: Text('An error occurred: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
