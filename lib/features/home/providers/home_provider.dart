import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:screen_state/screen_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/battery_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/notification_service.dart';
import '../../connections/providers/connections_provider.dart';
import '../../../core/providers/settings_provider.dart';

class HomeState {
  final List<Map<String, dynamic>> connectedUsers;
  final bool isStealthMode;
  final bool isLoading;
  final String? errorMessage;

  HomeState({
    required this.connectedUsers,
    required this.isStealthMode,
    this.isLoading = false,
    this.errorMessage,
  });

  HomeState copyWith({
    List<Map<String, dynamic>>? connectedUsers,
    bool? isStealthMode,
    bool? isLoading,
    String? errorMessage,
  }) {
    return HomeState(
      connectedUsers: connectedUsers ?? this.connectedUsers,
      isStealthMode: isStealthMode ?? this.isStealthMode,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class HomeNotifier extends StateNotifier<HomeState> with WidgetsBindingObserver {
  final Ref _ref;
  RealtimeChannel? _profileSubscription;
  RealtimeChannel? _notificationSubscription;
  RealtimeChannel? _connectionsSubscription;
  StreamSubscription<BatteryState>? _batterySubscription;
  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<ScreenStateEvent>? _screenSubscription; // Added missing declaration
  Timer? _stealthTimer;
  Timer? _syncTimer;
  bool _isAppInForeground = true;

  HomeNotifier(this._ref) : super(HomeState(connectedUsers: [], isStealthMode: false)) {
    WidgetsBinding.instance.addObserver(this);
    _initializeRealtime();

    // Listen for sync interval changes to dynamically restart timer
    _ref.listen<AppSettings>(appSettingsProvider, (previous, next) {
      if (previous?.syncIntervalMinutes != next.syncIntervalMinutes) {
        _restartSyncTimer(next.syncIntervalMinutes);
      }
    });
  }

  Future<void> _initializeRealtime() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      // 1. Initial Load of connections
      final repo = _ref.read(connectionsRepositoryProvider);
      final users = await repo.getConnectedUsers();
      state = state.copyWith(connectedUsers: users, isLoading: false);

      // 2. Fetch current privacy setting (Stealth Mode)
      final user = SupabaseService.client.auth.currentUser;
      if (user != null) {
        final profile = await SupabaseService.client
            .from('profiles')
            .select('privacy_mode')
            .eq('id', user.id)
            .single();
        state = state.copyWith(isStealthMode: profile['privacy_mode'] as bool? ?? false);
      }

      // 3. Start local updates
      _updateLocalDevicePresence(isOnline: true, status: 'using_phone');
      _startBatteryAndConnectivityListeners();

      // Start battery sync timer
      final initialMinutes = _ref.read(appSettingsProvider).syncIntervalMinutes;
      _restartSyncTimer(initialMinutes);

      // Sync auth session with background service so it can update status when screen is locked
      final session = SupabaseService.client.auth.currentSession;
      if (session != null) {
        FlutterBackgroundService().invoke('updateSession', {
          'refreshToken': session.refreshToken,
        });
      }

      // 4. Subscribe to Realtime Postgres changes on profiles table
      _profileSubscription = SupabaseService.client
          .channel('public:profiles')
          .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'profiles',
        callback: (payload) {
          _handleProfileUpdate(payload);
        },
      )
          .subscribe();

      // 5. Subscribe to Realtime Postgres changes on notifications table
      _notificationSubscription = SupabaseService.client
          .channel('public:notifications')
          .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'notifications',
        callback: (payload) {
          final newNotification = payload.newRecord;
          if (newNotification.isNotEmpty) {
            final receiverId = newNotification['receiver_id'] as String?;
            if (receiverId == user?.id) {
              // Show notification only if in-app alerts are enabled
              if (_ref.read(appSettingsProvider).inAppAlertsEnabled) {
                NotificationService.showAlert(
                  id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
                  title: newNotification['title'] ?? 'New Alert',
                  body: newNotification['body'] ?? '',
                );
              }
            }
          }
        },
      )
          .subscribe();

      // 6. Subscribe to connections and connection_requests to auto-refresh UI
      _connectionsSubscription = SupabaseService.client
          .channel('public:connections_refresh')
          .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'connection_requests',
        callback: (_) {
          _ref.invalidate(receivedRequestsProvider);
          _ref.invalidate(sentRequestsProvider);
        },
      )
          .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'connections',
        callback: (_) {
          // A connection was created/updated — refresh the full connected users list
          _refreshConnectedUsers();
        },
      ).subscribe();
      
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Database error: Please make sure you have run supabase_schema.sql in your Supabase SQL editor.\n\n$e',
      );
    }
  }

  void _restartSyncTimer(int minutes) {
    _syncTimer?.cancel();
    _syncTimer = null;
    
    if (minutes <= 0) {
      // Realtime - no periodic sync needed (only event-driven)
      return;
    }

    _syncTimer = Timer.periodic(Duration(minutes: minutes), (timer) {
      if (_isAppInForeground && !state.isStealthMode) {
        _updateLocalDevicePresence(isOnline: true, status: 'using_phone');
      }
    });
  }

  void _handleProfileUpdate(dynamic payload) {
    final newRecord = payload.newRecord;
    if (newRecord.isEmpty) return;

    final updatedId = newRecord['id'] as String?;
    if (updatedId == null) return;

    // Skip our own profile updates — we manage our own state locally
    final currentUserId = SupabaseService.client.auth.currentUser?.id;
    if (updatedId == currentUserId) return;

    // Check if the updated profile belongs to one of our connected users
    final index = state.connectedUsers.indexWhere((u) => u['id'] == updatedId);

    if (index != -1) {
      // Fast path: update the existing entry in-place
      final updatedList = List<Map<String, dynamic>>.from(state.connectedUsers);

      // Respect privacy toggles from DB record in visual updates
      final hidePresence = newRecord['privacy_mode'] as bool? ?? false;
      final filteredRecord = Map<String, dynamic>.from(newRecord);

      if (hidePresence) {
        filteredRecord['is_online'] = false;
        filteredRecord['activity_status'] = 'offline';
        filteredRecord['is_charging'] = false;
        filteredRecord['battery_percentage'] = 100;
      } else {
        if (newRecord['hide_online_status'] as bool? ?? false) {
          filteredRecord['is_online'] = false;
          filteredRecord['activity_status'] = 'offline';
        }
        if (newRecord['hide_battery_percentage'] as bool? ?? false) {
          filteredRecord['battery_percentage'] = 100;
          filteredRecord['is_charging'] = false;
        }
        if (newRecord['hide_activity_state'] as bool? ?? false) {
          filteredRecord['activity_status'] = 'offline';
        }
      }

      updatedList[index] = filteredRecord;
      state = state.copyWith(connectedUsers: updatedList);
    } else {
      // Slow path: this profile is not in our list yet, but we received an update for it.
      // This happens in a race condition when a connection is JUST accepted and the
      // connections-refresh hasn't completed before the first profile update fires.
      // Re-fetch the full connected users list to pick up the new connection + latest status.
      _refreshConnectedUsers();
    }
  }

  Future<void> _refreshConnectedUsers() async {
    try {
      final repo = _ref.read(connectionsRepositoryProvider);
      final updatedUsers = await repo.getConnectedUsers();
      if (mounted) {
        state = state.copyWith(connectedUsers: updatedUsers);
      }
    } catch (_) {
      // Silently ignore refresh failures
    }
  }

  Future<void> _updateLocalDevicePresence({
    required bool isOnline,
    required String status,
  }) async {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null || state.isStealthMode) return;

    final battery = await BatteryService.getBatteryPercentage();
    final charging = await BatteryService.isCharging();
    final now = DateTime.now().toUtc().toIso8601String();

    try {
      // Update central profiles table
      await SupabaseService.client.from('profiles').update({
        'is_online': isOnline,
        'activity_status': status,
        'battery_percentage': battery,
        'is_charging': charging,
        'last_seen': now,
      }).eq('id', user.id);

      // Append log entry to activity history if transitioning status
      await SupabaseService.client.from('activity_logs').insert({
        'user_id': user.id,
        'activity_type': charging ? 'charging' : (battery < 20 ? 'battery_update' : 'app_open'),
        'metadata': {
          'battery_percentage': battery,
          'is_charging': charging,
          'is_online': isOnline,
        }
      });
    } catch (_) {
      // Offline fallback
    }
  }

  void _startBatteryAndConnectivityListeners() {
    // Battery Listener
    _batterySubscription = BatteryService.batteryStateStream.listen((batteryState) async {
      if (!_isAppInForeground) return;

      final isCharging = batteryState == BatteryState.charging;
      final batteryPct = await BatteryService.getBatteryPercentage();

      final user = SupabaseService.client.auth.currentUser;
      if (user != null && !state.isStealthMode) {
        await SupabaseService.client.from('profiles').update({
          'is_charging': isCharging,
          'battery_percentage': batteryPct,
          'activity_status': isCharging ? 'charging' : 'using_phone',
        }).eq('id', user.id);

        await SupabaseService.client.from('activity_logs').insert({
          'user_id': user.id,
          'activity_type': isCharging ? 'charging' : 'battery_update',
          'metadata': {'battery_percentage': batteryPct, 'is_charging': isCharging}
        });
      }
    });

    // Internet connectivity listener
    _connectivitySubscription = ConnectivityService.connectivityStream.listen((isConnected) {
      if (!_isAppInForeground) return;
      if (isConnected) {
        _updateLocalDevicePresence(isOnline: true, status: 'using_phone');
      }
      // We intentionally do NOT set isOnline: false here.
      // If the device loses internet, it can't update Supabase anyway.
      // And if the OS restricts network in the background, this prevents false "offline" statuses.
    });

    // Screen State Listener (Foreground App)
    _screenSubscription = Screen().screenStateStream.listen((event) {
      // Using toString() for compatibility with older package versions
      final eventString = event.toString();

      if (eventString == 'ScreenStateEvent.SCREEN_OFF' || eventString == 'SCREEN_OFF') {
        _isAppInForeground = false;
        _updateLocalDevicePresence(isOnline: false, status: 'offline');
      } else if (eventString == 'ScreenStateEvent.SCREEN_ON' || eventString == 'SCREEN_ON' ||
          eventString == 'ScreenStateEvent.SCREEN_UNLOCKED' || eventString == 'SCREEN_UNLOCKED') {
        _isAppInForeground = true;
        _updateLocalDevicePresence(isOnline: true, status: 'using_phone');
      }
    });
  }

  Future<void> toggleStealthMode(bool enable) async {
    state = state.copyWith(isStealthMode: enable);
    final user = SupabaseService.client.auth.currentUser;
    if (user != null) {
      await SupabaseService.client
          .from('profiles')
          .update({'privacy_mode': enable})
          .eq('id', user.id);

      if (enable) {
        // Instant stealth - set user offline in the presence view
        await SupabaseService.client.from('profiles').update({
          'is_online': false,
          'activity_status': 'offline',
        }).eq('id', user.id);
      } else {
        // Resync presence
        _updateLocalDevicePresence(isOnline: true, status: 'using_phone');
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isAppInForeground = true;
      _updateLocalDevicePresence(isOnline: true, status: 'using_phone');
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _isAppInForeground = false;
      // Do nothing to Supabase! If they minimize the app, they are still "using_phone".
      // They will only be marked offline when SCREEN_OFF fires.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_profileSubscription != null) {
      SupabaseService.client.removeChannel(_profileSubscription!);
    }
    if (_notificationSubscription != null) {
      SupabaseService.client.removeChannel(_notificationSubscription!);
    }
    if (_connectionsSubscription != null) {
      SupabaseService.client.removeChannel(_connectionsSubscription!);
    }
    _batterySubscription?.cancel();
    _connectivitySubscription?.cancel();
    _screenSubscription?.cancel();
    _stealthTimer?.cancel();
    _syncTimer?.cancel();
    super.dispose();
  }
}

final homeProvider = StateNotifierProvider.autoDispose<HomeNotifier, HomeState>((ref) {
  return HomeNotifier(ref);
});