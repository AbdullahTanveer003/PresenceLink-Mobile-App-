import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../providers/profile_provider.dart';

class PrivacySettingsScreen extends ConsumerStatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  ConsumerState<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends ConsumerState<PrivacySettingsScreen> {
  bool _hideOnline = false;
  bool _hideBattery = false;
  bool _hideLastSeen = false;
  bool _hideActivity = false;
  bool _isInit = false;

  void _populatePrivacy(Map<String, dynamic> data) {
    if (_isInit) return;
    _hideOnline = data['hide_online_status'] ?? false;
    _hideBattery = data['hide_battery_percentage'] ?? false;
    _hideLastSeen = data['hide_last_seen'] ?? false;
    _hideActivity = data['hide_activity_state'] ?? false;
    _isInit = true;
  }

  Future<void> _updatePrivacySetting() async {
    try {
      await ref.read(profileProvider.notifier).updatePrivacy(
            hideOnline: _hideOnline,
            hideBattery: _hideBattery,
            hideLastSeen: _hideLastSeen,
            hideActivity: _hideActivity,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Privacy settings updated!'),
          backgroundColor: AppColors.secondary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save settings: $e'),
          backgroundColor: AppColors.lowBattery,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Privacy & Sharing'),
      ),
      body: profileAsync.when(
        data: (profile) {
          _populatePrivacy(profile);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'SHARING PARAMETERS',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.offline),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: _hideOnline,
                        onChanged: (val) {
                          setState(() {
                            _hideOnline = val;
                          });
                          _updatePrivacySetting();
                        },
                        title: const Text('Hide Online Status'),
                        subtitle: const Text('Your connections will see you as offline even when active.'),
                      ),
                      const Divider(height: 0.5),
                      SwitchListTile(
                        value: _hideBattery,
                        onChanged: (val) {
                          setState(() {
                            _hideBattery = val;
                          });
                          _updatePrivacySetting();
                        },
                        title: const Text('Hide Battery Level'),
                        subtitle: const Text('Mask your battery percentage and charging state completely.'),
                      ),
                      const Divider(height: 0.5),
                      SwitchListTile(
                        value: _hideLastSeen,
                        onChanged: (val) {
                          setState(() {
                            _hideLastSeen = val;
                          });
                          _updatePrivacySetting();
                        },
                        title: const Text('Hide Last Seen Timestamp'),
                        subtitle: const Text('Connections will not see your last phone touch timestamp.'),
                      ),
                      const Divider(height: 0.5),
                      SwitchListTile(
                        value: _hideActivity,
                        onChanged: (val) {
                          setState(() {
                            _hideActivity = val;
                          });
                          _updatePrivacySetting();
                        },
                        title: const Text('Hide Current Activity state'),
                        subtitle: const Text('Mask Sleeping, Idle, and low battery status tags.'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Changes are instantly applied to Supabase database. Stealth Mode on the main dashboard overrides all parameters.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => ShimmerLoading.buildListSkeleton(context),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
