import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../connections/providers/connections_provider.dart';
import '../providers/presence_provider.dart';
import 'activity_timeline_screen.dart';

class UserDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> profile;

  const UserDetailScreen({super.key, required this.profile});

  @override
  ConsumerState<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends ConsumerState<UserDetailScreen> {
  bool _isNudging = false;
  bool _isRemoving = false;

  Future<void> _nudgeUser() async {
    setState(() {
      _isNudging = true;
    });

    try {
      final userId = widget.profile['id'] as String;
      await ref.read(presenceRepositoryProvider).sendCheckInNudge(userId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nudged ${widget.profile['full_name'] ?? 'Friend'} successfully!'),
          backgroundColor: AppColors.secondary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to nudge: $e'), backgroundColor: AppColors.lowBattery),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isNudging = false;
        });
      }
    }
  }

  Future<void> _removeConnection() async {
    final userId = widget.profile['id'] as String;
    final name = widget.profile['full_name'] as String? ?? 'this user';

    final confirm = await showDialog<bool>(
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
          'Are you sure you want to disconnect from $name?\n\nYou will no longer share presence details with each other.',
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
    );

    if (confirm != true) return;

    setState(() => _isRemoving = true);
    try {
      await ref.read(connectionsRepositoryProvider).removeConnection(userId);
      ref.invalidate(connectedUsersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Disconnected from $name'),
          backgroundColor: AppColors.lowBattery,
        ),
      );
      Navigator.of(context).pop(); // Go back to connections list
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.lowBattery,
        ),
      );
    } finally {
      if (mounted) setState(() => _isRemoving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.profile;
    final isOnline = user['is_online'] as bool? ?? false;
    final isCharging = user['is_charging'] as bool? ?? false;
    final batteryPct = user['battery_percentage'] as int? ?? 100;
    final lastSeenStr = user['last_seen'] != null
        ? DateTime.parse(user['last_seen'])
        : DateTime.now();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isStealth = user['privacy_mode'] as bool? ?? false;
    final activityStatus = user['activity_status'] as String? ?? 'offline';

    // Visual indicators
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

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: Text(user['full_name'] ?? 'Detail'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Sleek Profile Header
            Center(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isStealth
                                ? Colors.deepPurple
                                : (isOnline ? AppColors.online : AppColors.offline),
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (isOnline ? AppColors.online : AppColors.offline).withValues(alpha: 0.2),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
                      CircleAvatar(
                        radius: 50,
                        backgroundImage: user['avatar_url'] != null
                            ? NetworkImage(user['avatar_url'])
                            : null,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                        child: user['avatar_url'] == null
                            ? const Icon(Icons.person, color: AppColors.primary, size: 50)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user['full_name'] ?? 'Friend',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '@${user['username'] ?? 'username'}',
                    style: TextStyle(
                      fontSize: 15,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                  if (user['bio'] != null && (user['bio'] as String).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        '"${user['bio']}"',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 14),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),

            // 2. Battery gauge Section
            if (isOnline) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
                  child: Column(
                    children: [
                      const Text(
                        'BATTERY LEVEL',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                      ),
                      const SizedBox(height: 16),
                      // Circular Battery gauge
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 120,
                            height: 120,
                            child: CircularProgressIndicator(
                              value: batteryPct / 100.0,
                              strokeWidth: 10,
                              backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                batteryPct < 20 ? AppColors.lowBattery : AppColors.online,
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isCharging)
                                    const Icon(Icons.flash_on, color: AppColors.charging, size: 20)
                                        .animate(onPlay: (c) => c.repeat())
                                        .fadeIn(duration: 500.ms),
                                  Text(
                                    '$batteryPct%',
                                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                              Text(
                                isCharging ? 'Charging' : (batteryPct < 20 ? 'Low Battery' : 'Standard'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: batteryPct < 20 ? AppColors.lowBattery : AppColors.offline,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ).animate().scale(duration: 500.ms, curve: Curves.bounceOut),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 3. Grid details
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                 _buildInfoCard(
                  isDark,
                  isStealth ? Icons.visibility_off : Icons.signal_wifi_4_bar,
                  'Connectivity',
                  isStealth ? 'Stealth Mode' : (isOnline ? 'Online' : 'Offline'),
                  isStealth ? Colors.deepPurple : (isOnline ? AppColors.online : AppColors.offline),
                ),
                _buildInfoCard(
                  isDark,
                  statusIcon,
                  'Current Activity',
                  displayStatus,
                  statusColor,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 4. Quick interactive actions
            ElevatedButton.icon(
              onPressed: _isNudging ? null : _nudgeUser,
              icon: _isNudging
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)))
                  : const Icon(Icons.notifications_active_outlined),
              label: Text(_isNudging ? 'Nudging...' : 'Send Check-in Nudge'),
            ),
            const SizedBox(height: 12),

            // Remove Connection button
            OutlinedButton.icon(
              onPressed: _isRemoving ? null : _removeConnection,
              icon: _isRemoving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.lowBattery),
                      ),
                    )
                  : const Icon(Icons.person_remove_outlined, color: AppColors.lowBattery),
              label: Text(
                _isRemoving ? 'Removing...' : 'Remove Connection',
                style: const TextStyle(color: AppColors.lowBattery),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.lowBattery),
                minimumSize: const Size.fromHeight(48),
              ),
            ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
            const SizedBox(height: 16),

            // 5. Navigate to Activity Logs
            Card(
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ActivityTimelineScreen(
                        userId: user['id'],
                        fullName: user['full_name'] ?? 'Friend',
                      ),
                    ),
                  );
                },
                leading: const Icon(Icons.history_toggle_off, color: AppColors.primary),
                title: const Text('Activity History Logs', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('View historical battery state and unlock touchlogs.'),
                trailing: const Icon(Icons.chevron_right),
              ),
            ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(bool isDark, IconData icon, String label, String value, Color color) {
    return Container(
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
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.offline),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
