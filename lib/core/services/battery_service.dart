import 'dart:async';
import 'package:battery_plus/battery_plus.dart';

class BatteryService {
  BatteryService._();

  static final Battery _battery = Battery();

  /// Gets the current battery percentage
  static Future<int> getBatteryPercentage() async {
    try {
      return await _battery.batteryLevel;
    } catch (_) {
      return 100;
    }
  }

  /// Gets whether the phone is currently charging
  static Future<bool> isCharging() async {
    try {
      final state = await _battery.batteryState;
      return state == BatteryState.charging;
    } catch (_) {
      return false;
    }
  }

  /// Exposes a stream of battery state events
  static Stream<BatteryState> get batteryStateStream => _battery.onBatteryStateChanged;
}
