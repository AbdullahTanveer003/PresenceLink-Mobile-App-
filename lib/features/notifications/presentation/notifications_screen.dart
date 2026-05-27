import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  Future<void> _markRead(String notificationId, bool alreadyRead) async {
    if (alreadyRead) return;
    try {
      await ref.read(notificationsRepositoryProvider).markAsRead(notificationId);
      ref.invalidate(notificationsProvider);
    } catch (_) {}
  }

  Future<void> _delete(String notificationId) async {
    try {
      await ref.read(notificationsRepositoryProvider).deleteNotification(notificationId);
      ref.invalidate(notificationsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification dismissed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to dismiss: $e'), backgroundColor: AppColors.lowBattery),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Alerts Center'),
      ),
      body: notificationsAsync.when(
        data: (alerts) {
          if (alerts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: isDark ? Colors.grey[800] : Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'All caught up!',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No new alerts or check-ins.',
                    style: TextStyle(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: alerts.length,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            itemBuilder: (context, index) {
              final alert = alerts[index];
              final id = alert['id'] as String;
              final type = alert['type'] as String? ?? 'general';
              final title = alert['title'] ?? 'Alert';
              final body = alert['body'] ?? '';
              final isRead = alert['read'] as bool? ?? false;
              final timestamp = alert['created_at'] != null
                  ? DateTime.parse(alert['created_at'])
                  : DateTime.now();

              final sender = alert['sender_profile'] ?? {};

              // Styling per notification type
              IconData icon = Icons.info_outline;
              Color color = AppColors.primary;

              switch (type) {
                case 'connection_request':
                  icon = Icons.person_add_outlined;
                  color = AppColors.accent;
                  break;
                case 'connection_accepted':
                  icon = Icons.link;
                  color = AppColors.secondary;
                  break;
                case 'low_battery':
                  icon = Icons.battery_alert;
                  color = AppColors.lowBattery;
                  break;
                case 'emergency':
                  icon = Icons.warning_amber;
                  color = AppColors.lowBattery;
                  break;
              }

              return Dismissible(
                key: Key(id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => _delete(id),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.lowBattery.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
                ),
                child: Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  elevation: isRead ? 0 : 2,
                  child: ListTile(
                    onTap: () => _markRead(id, isRead),
                    leading: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircleAvatar(
                          backgroundImage: sender['avatar_url'] != null
                              ? NetworkImage(sender['avatar_url'])
                              : null,
                          backgroundColor: color.withValues(alpha: 0.12),
                          child: sender['avatar_url'] == null
                              ? Icon(icon, color: color)
                              : null,
                        ),
                        if (!isRead)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                    title: Text(
                      title,
                      style: TextStyle(
                        fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                        color: isRead
                            ? (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)
                            : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(body),
                        const SizedBox(height: 6),
                        Text(
                          DateFormatter.formatDateTime(timestamp),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ).animate().fadeIn(duration: 300.ms, delay: (index * 40).ms);
            },
          );
        },
        loading: () => ShimmerLoading.buildListSkeleton(context),
        error: (err, _) => Center(child: Text('Error loading alerts: $err')),
      ),
    );
  }
}
