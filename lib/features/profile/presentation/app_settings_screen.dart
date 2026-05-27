import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/settings_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/presentation/login_screen.dart';
import '../providers/profile_provider.dart';

class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System Default';
      case ThemeMode.light:
        return 'Light Theme';
      case ThemeMode.dark:
        return 'Dark Theme';
    }
  }

  ThemeMode _stringToThemeMode(String val) {
    switch (val) {
      case 'Light Theme':
        return ThemeMode.light;
      case 'Dark Theme':
        return ThemeMode.dark;
      case 'System Default':
      default:
        return ThemeMode.system;
    }
  }

  String _syncIntervalToString(int minutes) {
    switch (minutes) {
      case 0:
        return 'Realtime';
      case 5:
        return '5 minutes';
      case 15:
        return '15 minutes';
      case 30:
        return '30 minutes';
      default:
        return '5 minutes';
    }
  }

  int _stringToSyncInterval(String val) {
    switch (val) {
      case 'Realtime':
        return 0;
      case '5 minutes':
        return 5;
      case '15 minutes':
        return 15;
      case '30 minutes':
        return 30;
      default:
        return 5;
    }
  }

  Future<void> _handleDeleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account', style: TextStyle(color: AppColors.lowBattery)),
        content: const Text('Are you absolutely sure you want to delete your account? This action is permanent and will wipe all your connection profiles.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.lowBattery),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ref.read(profileProvider.notifier).deleteUserAccount();
      await ref.read(authProvider.notifier).logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account successfully deleted.')),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete account: $e'), backgroundColor: AppColors.lowBattery),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: const Text('App Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Theme and UI Section
            const Text(
              'INTERFACE PARAMETERS',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.offline),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.palette_outlined, color: AppColors.primary),
                    title: const Text('Active UI Theme'),
                    trailing: DropdownButton<String>(
                      value: _themeModeToString(settings.themeMode),
                      underline: const SizedBox(),
                      onChanged: (val) {
                        if (val != null) {
                          settingsNotifier.setTheme(_stringToThemeMode(val));
                        }
                      },
                      items: ['System Default', 'Light Theme', 'Dark Theme']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                    ),
                  ),
                  const Divider(height: 0.5),
                  SwitchListTile(
                    value: settings.inAppAlertsEnabled,
                    onChanged: (val) {
                      settingsNotifier.setInAppAlerts(val);
                    },
                    secondary: const Icon(Icons.notifications_none, color: AppColors.secondary),
                    title: const Text('In-App Alerts'),
                    subtitle: const Text('Enable alerts for connection low battery or check-in notifications.'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 2. Sync cycles
            const Text(
              'BACKGROUND SYNCING',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.offline),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.sync, color: AppColors.accent),
                title: const Text('Battery Sync Interval'),
                trailing: DropdownButton<String>(
                  value: _syncIntervalToString(settings.syncIntervalMinutes),
                  underline: const SizedBox(),
                  onChanged: (val) {
                    if (val != null) {
                      settingsNotifier.setSyncInterval(_stringToSyncInterval(val));
                    }
                  },
                  items: ['Realtime', '5 minutes', '15 minutes', '30 minutes']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // 3. Dangerous account deletion card
            const Text(
              'ACCOUNT STATUS',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.lowBattery),
            ),
            const SizedBox(height: 12),
            Card(
              color: AppColors.lowBattery.withValues(alpha: 0.06),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.lowBattery, width: 1),
              ),
              child: ListTile(
                leading: const Icon(Icons.delete_forever, color: AppColors.lowBattery),
                title: const Text('Delete Account Permanently', style: TextStyle(color: AppColors.lowBattery, fontWeight: FontWeight.bold)),
                subtitle: const Text('Wipe all connection data and auth credentials from Supabase.'),
                onTap: _handleDeleteAccount,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
