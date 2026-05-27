import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../providers/presence_provider.dart';

class ActivityTimelineScreen extends ConsumerWidget {
  final String userId;
  final String fullName;

  const ActivityTimelineScreen({
    super.key,
    required this.userId,
    required this.fullName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(activityLogsProvider(userId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: Text("$fullName's History"),
      ),
      body: logsAsync.when(
        data: (logs) {
          if (logs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history,
                    size: 64,
                    color: isDark ? Colors.grey[800] : Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No historical presence logs found.',
                    style: TextStyle(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: logs.length,
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            itemBuilder: (context, index) {
              final log = logs[index];
              final type = log['activity_type'] as String? ?? 'app_open';
              final timestamp = log['timestamp'] != null
                  ? DateTime.parse(log['timestamp'])
                  : DateTime.now();

              final isLast = index == logs.length - 1;

              // Visual styling per activity log item
              IconData logIcon = Icons.android;
              Color logColor = AppColors.primary;
              String title = 'App opened';

              switch (type) {
                case 'charging':
                  logIcon = Icons.flash_on;
                  logColor = AppColors.charging;
                  title = 'Started charging';
                  break;
                case 'battery_update':
                  final metadata = log['metadata'] ?? {};
                  final pct = metadata['battery_percentage'] ?? 100;
                  logIcon = pct < 20 ? Icons.battery_alert : Icons.battery_std;
                  logColor = pct < 20 ? AppColors.lowBattery : AppColors.online;
                  title = 'Battery level at $pct%';
                  break;
                case 'idle':
                  logIcon = Icons.hourglass_empty;
                  logColor = AppColors.idle;
                  title = 'Phone went idle';
                  break;
                case 'screen_on':
                  logIcon = Icons.visibility;
                  logColor = AppColors.primary;
                  title = 'Screen turned on';
                  break;
                case 'screen_off':
                  logIcon = Icons.visibility_off;
                  logColor = AppColors.offline;
                  title = 'Screen turned off';
                  break;
                case 'unlock':
                  logIcon = Icons.lock_open;
                  logColor = AppColors.secondary;
                  title = 'Phone unlocked';
                  break;
                case 'emergency':
                  logIcon = Icons.warning_amber;
                  logColor = AppColors.lowBattery;
                  title = 'Triggered Emergency Mode';
                  break;
                case 'offline':
                  logIcon = Icons.power_settings_new;
                  logColor = AppColors.offline;
                  title = 'Went offline';
                  break;
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Timeline nodes and vertical connection line
                    Column(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: logColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(color: logColor, width: 2),
                          ),
                          child: Icon(logIcon, color: logColor, size: 18),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 16),

                    // Log detail card
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 24.0),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkCard : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormatter.formatDateTime(timestamp),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 300.ms, delay: (index * 50).ms);
            },
          );
        },
        loading: () => ShimmerLoading.buildListSkeleton(context),
        error: (err, _) => Center(child: Text('Error loading history: $err')),
      ),
    );
  }
}
