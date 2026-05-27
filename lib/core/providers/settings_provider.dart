import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kThemeKey = 'app_theme_mode';
const _kAlertsKey = 'in_app_alerts';
const _kSyncIntervalKey = 'battery_sync_interval_minutes';

class AppSettings {
  final ThemeMode themeMode;
  final bool inAppAlertsEnabled;
  /// 0 = realtime (event-driven only), otherwise periodic minutes
  final int syncIntervalMinutes;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.inAppAlertsEnabled = true,
    this.syncIntervalMinutes = 5,
  });

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? inAppAlertsEnabled,
    int? syncIntervalMinutes,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      inAppAlertsEnabled: inAppAlertsEnabled ?? this.inAppAlertsEnabled,
      syncIntervalMinutes: syncIntervalMinutes ?? this.syncIntervalMinutes,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier() : super(const AppSettings()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(_kThemeKey) ?? ThemeMode.system.index;
    final alerts = prefs.getBool(_kAlertsKey) ?? true;
    final interval = prefs.getInt(_kSyncIntervalKey) ?? 5;
    state = AppSettings(
      themeMode: ThemeMode.values[themeIndex.clamp(0, ThemeMode.values.length - 1)],
      inAppAlertsEnabled: alerts,
      syncIntervalMinutes: interval,
    );
  }

  Future<void> setTheme(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kThemeKey, mode.index);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setInAppAlerts(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAlertsKey, enabled);
    state = state.copyWith(inAppAlertsEnabled: enabled);
  }

  Future<void> setSyncInterval(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSyncIntervalKey, minutes);
    state = state.copyWith(syncIntervalMinutes: minutes);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) {
  return AppSettingsNotifier();
});
