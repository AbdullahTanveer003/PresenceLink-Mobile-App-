import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:screen_state/screen_state.dart';
import 'core/constants/app_theme.dart';
import 'core/services/supabase_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/battery_service.dart';
import 'features/onboarding/presentation/splash_screen.dart';
import 'core/providers/settings_provider.dart';

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Background isolates need their own initialization
  try {
    await SupabaseService.initialize();
  } catch (e) {
    debugPrint('Background Supabase init failed: $e');
  }

  // Listen for session updates from foreground app
  service.on('updateSession').listen((event) async {
    final refreshToken = event?['refreshToken'] as String?;
    if (refreshToken != null) {
      try {
        await SupabaseService.client.auth.setSession(refreshToken);
      } catch (e) {
        debugPrint('Failed to set background session: $e');
      }
    }
  });

  Screen().screenStateStream.listen((ScreenStateEvent event) async {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null) return;
    
    // Check battery in background
    final battery = await BatteryService.getBatteryPercentage();
    final charging = await BatteryService.isCharging();
    final now = DateTime.now().toUtc().toIso8601String();

    bool isOnline = false;
    String status = 'offline';

    if (event == ScreenStateEvent.SCREEN_UNLOCKED || event == ScreenStateEvent.SCREEN_ON) {
      isOnline = true;
      status = 'using_phone';
    } else if (event == ScreenStateEvent.SCREEN_OFF) {
      isOnline = false;
      status = 'offline';
    }

    try {
      // Respect stealth mode
      final profile = await SupabaseService.client
          .from('profiles')
          .select('privacy_mode')
          .eq('id', user.id)
          .single();
          
      if (profile['privacy_mode'] == true) return;

      await SupabaseService.client.from('profiles').update({
        'is_online': isOnline,
        'activity_status': status,
        'battery_percentage': battery,
        'is_charging': charging,
        'last_seen': now,
      }).eq('id', user.id).timeout(const Duration(seconds: 5));
    } catch (_) {}
  });
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  return true;
}

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'presencelink_channel',
      initialNotificationTitle: 'PresenceLink',
      initialNotificationContent: 'Running in background to track presence',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Core Services
  try {
    await SupabaseService.initialize();
    await NotificationService.initialize();
    await initializeBackgroundService();
  } catch (e) {
    debugPrint('Service initialization error: $e');
  }

  runApp(
    const ProviderScope(
      child: PresenceLinkApp(),
    ),
  );
}

class PresenceLinkApp extends ConsumerWidget {
  const PresenceLinkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'PresenceLink',
      debugShowCheckedModeBanner: false,
      themeMode: ref.watch(appSettingsProvider).themeMode, // Supports responsive system Dark/Light mode
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
