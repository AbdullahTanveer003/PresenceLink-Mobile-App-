import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../presence/presentation/user_detail_screen.dart';
import '../providers/connections_provider.dart';

class ConnectedUsersScreen extends ConsumerStatefulWidget {
  const ConnectedUsersScreen({super.key});

  @override
  ConsumerState<ConnectedUsersScreen> createState() => _ConnectedUsersScreenState();
}

class _ConnectedUsersScreenState extends ConsumerState<ConnectedUsersScreen> {
  String _searchFilter = '';

  Future<void> _removeConnection(String userId, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Connection'),
        content: Text('Are you sure you want to disconnect from $name? You will no longer share presence details.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.lowBattery),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ref.read(connectionsRepositoryProvider).removeConnection(userId);
      ref.invalidate(connectedUsersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Disconnected from $name')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error disconnecting: $e'), backgroundColor: AppColors.lowBattery),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(connectedUsersProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: const Text('My Connections'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: TextField(
              onChanged: (val) => setState(() => _searchFilter = val),
              decoration: InputDecoration(
                hintText: 'Search connections...',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              ),
            ),
          ),
          Expanded(
            child: friendsAsync.when(
              data: (friends) {
                final filtered = friends.where((f) {
                  final name = (f['full_name'] as String? ?? '').toLowerCase();
                  final username = (f['username'] as String? ?? '').toLowerCase();
                  return name.contains(_searchFilter.toLowerCase()) ||
                      username.contains(_searchFilter.toLowerCase());
                }).toList();

                // Sort: Online first, then offline
                filtered.sort((a, b) {
                  final aOnline = a['is_online'] as bool? ?? false;
                  final bOnline = b['is_online'] as bool? ?? false;
                  if (aOnline && !bOnline) return -1;
                  if (!aOnline && bOnline) return 1;
                  return 0;
                });

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.group_off_outlined,
                          size: 64,
                          color: isDark ? Colors.grey[800] : Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchFilter.isEmpty
                              ? 'No connected users yet.'
                              : 'No matches found.',
                          style: TextStyle(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  itemBuilder: (context, index) {
                    final friend = filtered[index];
                    final isStealth = friend['privacy_mode'] as bool? ?? false;
                    final isOnline = friend['is_online'] as bool? ?? false;
                    final activityStatus = friend['activity_status'] as String? ?? 'offline';
                    final isCharging = friend['is_charging'] as bool? ?? false;
                    final batteryLevel = friend['battery_percentage'] as int? ?? 100;
                    final lastSeen = friend['last_seen'] != null
                        ? DateTime.parse(friend['last_seen'])
                        : DateTime.now();

                    return Dismissible(
                      key: ValueKey(friend['id']),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.lowBattery,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_remove, color: Colors.white, size: 26),
                            SizedBox(height: 4),
                            Text('Remove', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      confirmDismiss: (direction) async {
                        return await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            title: const Row(
                              children: [
                                Icon(Icons.person_remove_outlined, color: AppColors.lowBattery),
                                SizedBox(width: 10),
                                Text('Remove Connection'),
                              ],
                            ),
                            content: Text(
                              'Disconnect from ${friend['full_name'] ?? 'User'}? You will no longer share presence details.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.of(ctx).pop(true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.lowBattery,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Disconnect'),
                              ),
                            ],
                          ),
                        ) ?? false;
                      },
                      onDismissed: (_) {
                        _removeConnection(friend['id'], friend['full_name'] ?? 'User');
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => UserDetailScreen(profile: friend),
                              ),
                            );
                          },
                          leading: Stack(
                            children: [
                              CircleAvatar(
                                backgroundImage: friend['avatar_url'] != null
                                    ? NetworkImage(friend['avatar_url'])
                                    : null,
                                backgroundColor: AppColors.primary.withOpacity(0.2),
                                child: friend['avatar_url'] == null
                                    ? const Icon(Icons.person, color: AppColors.primary)
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: isStealth
                                        ? Colors.deepPurple
                                        : (isOnline ? AppColors.online : AppColors.offline),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark ? AppColors.darkCard : Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          title: Text(
                            friend['full_name'] ?? 'Friend',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Row(
                            children: [
                              Text(
                                isStealth
                                    ? 'Stealth Mode'
                                    : (activityStatus == 'signed_out'
                                        ? 'Signed Out'
                                        : (isOnline ? 'Online' : DateFormatter.formatLastActive(lastSeen))),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isStealth
                                      ? Colors.deepPurple
                                      : (activityStatus == 'signed_out'
                                          ? Colors.grey
                                          : (isOnline
                                              ? AppColors.online
                                              : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary))),
                                ),
                              ),
                              if (isOnline) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  isCharging ? Icons.battery_charging_full : Icons.battery_std,
                                  size: 14,
                                  color: isCharging
                                      ? AppColors.charging
                                      : (batteryLevel < 20 ? AppColors.lowBattery : AppColors.online),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$batteryLevel%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: batteryLevel < 20
                                        ? AppColors.lowBattery
                                        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.more_vert),
                            onPressed: () {
                              showModalBottomSheet(
                                context: context,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                                ),
                                builder: (context) => SafeArea(
                                  child: Wrap(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                                        child: Text(
                                          friend['full_name'] ?? 'User',
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      const Divider(height: 1),
                                      ListTile(
                                        leading: const Icon(Icons.person),
                                        title: const Text('View Profile Details'),
                                        onTap: () {
                                          Navigator.of(context).pop();
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => UserDetailScreen(profile: friend),
                                            ),
                                          );
                                        },
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.person_remove, color: AppColors.lowBattery),
                                        title: const Text('Remove Connection', style: TextStyle(color: AppColors.lowBattery)),
                                        subtitle: const Text('Stop sharing presence data'),
                                        onTap: () {
                                          Navigator.of(context).pop();
                                          _removeConnection(friend['id'], friend['full_name'] ?? 'User');
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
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
