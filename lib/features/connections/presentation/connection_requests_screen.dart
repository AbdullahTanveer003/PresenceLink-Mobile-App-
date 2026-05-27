import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../providers/connections_provider.dart';

class ConnectionRequestsScreen extends ConsumerStatefulWidget {
  const ConnectionRequestsScreen({super.key});

  @override
  ConsumerState<ConnectionRequestsScreen> createState() => _ConnectionRequestsScreenState();
}

class _ConnectionRequestsScreenState extends ConsumerState<ConnectionRequestsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleAccept(String requestId) async {
    try {
      await ref.read(connectionsRepositoryProvider).acceptRequest(requestId);
      ref.invalidate(receivedRequestsProvider);
      ref.invalidate(connectedUsersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection accepted!'), backgroundColor: AppColors.secondary),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to accept: $e'), backgroundColor: AppColors.lowBattery),
      );
    }
  }

  Future<void> _handleReject(String requestId) async {
    try {
      await ref.read(connectionsRepositoryProvider).rejectRequest(requestId);
      ref.invalidate(receivedRequestsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection request declined.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to decline: $e'), backgroundColor: AppColors.lowBattery),
      );
    }
  }

  Future<void> _handleCancel(String requestId) async {
    try {
      await ref.read(connectionsRepositoryProvider).deleteRequest(requestId);
      ref.invalidate(sentRequestsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection request cancelled.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to cancel request: $e'), backgroundColor: AppColors.lowBattery),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final receivedAsync = ref.watch(receivedRequestsProvider);
    final sentAsync = ref.watch(sentRequestsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Requests Inbox'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: isDark ? Colors.grey[400] : Colors.grey[600],
          tabs: const [
            Tab(text: 'Received'),
            Tab(text: 'Sent'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. RECEIVED REQUESTS TAB
          receivedAsync.when(
            data: (requests) {
              if (requests.isEmpty) {
                return _buildEmptyState(
                  isDark,
                  Icons.mark_email_read_outlined,
                  'Your inbox is empty!',
                  'Incoming requests will appear here.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: requests.length,
                itemBuilder: (context, index) {
                  final req = requests[index];
                  final sender = req['sender_profile'] ?? {};
                  final requestId = req['id'] as String;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundImage: sender['avatar_url'] != null
                                ? NetworkImage(sender['avatar_url'])
                                : null,
                            backgroundColor: AppColors.primary.withOpacity(0.2),
                            child: sender['avatar_url'] == null
                                ? const Icon(Icons.person, color: AppColors.primary)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sender['full_name'] ?? 'Someone',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                Text('@${sender['username'] ?? 'username'}'),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: AppColors.online, size: 30),
                            onPressed: () => _handleAccept(requestId),
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel, color: AppColors.lowBattery, size: 30),
                            onPressed: () => _handleReject(requestId),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(duration: 300.ms, delay: (index * 50).ms);
                },
              );
            },
            loading: () => ShimmerLoading.buildListSkeleton(context),
            error: (err, _) => Center(child: Text('Error: $err')),
          ),

          // 2. SENT REQUESTS TAB
          sentAsync.when(
            data: (requests) {
              if (requests.isEmpty) {
                return _buildEmptyState(
                  isDark,
                  Icons.outgoing_mail,
                  'No pending invites.',
                  'Find people to share activity presence.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: requests.length,
                itemBuilder: (context, index) {
                  final req = requests[index];
                  final receiver = req['receiver_profile'] ?? {};
                  final requestId = req['id'] as String;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundImage: receiver['avatar_url'] != null
                                ? NetworkImage(receiver['avatar_url'])
                                : null,
                            backgroundColor: AppColors.primary.withOpacity(0.2),
                            child: receiver['avatar_url'] == null
                                ? const Icon(Icons.person, color: AppColors.primary)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  receiver['full_name'] ?? 'Someone',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                Text('@${receiver['username'] ?? 'username'}'),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () => _handleCancel(requestId),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                              foregroundColor: isDark ? Colors.white : Colors.black,
                              minimumSize: const Size(60, 36),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(duration: 300.ms, delay: (index * 50).ms);
                },
              );
            },
            loading: () => ShimmerLoading.buildListSkeleton(context),
            error: (err, _) => Center(child: Text('Error: $err')),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, IconData icon, String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: isDark ? Colors.grey[800] : Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
