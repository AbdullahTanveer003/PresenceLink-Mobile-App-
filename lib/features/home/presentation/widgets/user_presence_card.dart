import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../presence/presentation/user_detail_screen.dart';

class UserPresenceCard extends StatelessWidget {
  final Map<String, dynamic> user;

  const UserPresenceCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isOnline = user['is_online'] as bool? ?? false;
    final isCharging = user['is_charging'] as bool? ?? false;
    final batteryPct = user['battery_percentage'] as int? ?? 100;
    final lastSeenStr = user['last_seen'] != null
        ? DateTime.parse(user['last_seen'])
        : DateTime.now();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isStealth = user['privacy_mode'] as bool? ?? false;
    final activityStatus = user['activity_status'] as String? ?? 'offline';

    // Map status slug to visual representation
    String displayStatus = 'Offline';
    Color statusColor = AppColors.offline;
    IconData statusIcon = Icons.power_settings_new;

    if (isStealth) {
      displayStatus = 'Stealth Mode';
      statusColor = Colors.deepPurple;
      statusIcon = Icons.visibility_off;
    } else if (activityStatus == 'signed_out') {
      displayStatus = 'Signed Out';
      statusColor = Colors.grey;
      statusIcon = Icons.exit_to_app;
    } else if (isOnline) {
      final statusSlug = user['activity_status'] as String? ?? 'online';
      switch (statusSlug) {
        case 'charging':
          displayStatus = 'Charging';
          statusColor = AppColors.charging;
          statusIcon = Icons.flash_on;
          break;
        case 'sleeping':
          displayStatus = 'Sleeping';
          statusColor = AppColors.sleeping;
          statusIcon = Icons.nights_stay;
          break;
        case 'idle':
          displayStatus = 'Idle';
          statusColor = AppColors.idle;
          statusIcon = Icons.hourglass_empty;
          break;
        case 'low_battery':
          displayStatus = 'Low Battery';
          statusColor = AppColors.lowBattery;
          statusIcon = Icons.battery_alert;
          break;
        default:
          displayStatus = 'Active now';
          statusColor = AppColors.online;
          statusIcon = Icons.phone_android;
      }
    } else {
      displayStatus = DateFormatter.formatLastActive(lastSeenStr);
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => UserDetailScreen(profile: user),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              // Avatar Stack with online halo
              Stack(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundImage: user['avatar_url'] != null
                        ? NetworkImage(user['avatar_url'])
                        : null,
                    backgroundColor: AppColors.primary.withOpacity(0.2),
                    child: user['avatar_url'] == null
                        ? const Icon(Icons.person, color: AppColors.primary, size: 28)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 15,
                      height: 15,
                      decoration: BoxDecoration(
                        color: isStealth
                            ? Colors.deepPurple
                            : (isOnline ? AppColors.online : AppColors.offline),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),

              // Profile names & status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user['full_name'] ?? 'Friend',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(statusIcon, size: 14, color: statusColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            displayStatus,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: isOnline
                                  ? statusColor
                                  : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                              fontWeight: isOnline ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Battery status gauge (Right side)
              if (isOnline) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isCharging ? Icons.battery_charging_full : Icons.battery_std,
                        size: 16,
                        color: isCharging
                            ? AppColors.charging
                            : (batteryPct < 20 ? AppColors.lowBattery : AppColors.online),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$batteryPct%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: batteryPct < 20
                              ? AppColors.lowBattery
                              : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                        ),
                      ),
                    ],
                  ),
                ).animate().scale(duration: 300.ms, curve: Curves.easeOutBack),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
