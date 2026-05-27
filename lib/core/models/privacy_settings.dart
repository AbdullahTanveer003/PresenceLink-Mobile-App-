class PrivacySettings {
  final String userId;
  final bool showOnlineStatus;
  final bool showLastSeen;
  final bool showBatteryLevel;
  final bool showActivity;
  final bool showConnectionType;

  const PrivacySettings({
    required this.userId,
    this.showOnlineStatus = true,
    this.showLastSeen = true,
    this.showBatteryLevel = true,
    this.showActivity = true,
    this.showConnectionType = true,
  });

  factory PrivacySettings.fromJson(Map<String, dynamic> json) {
    return PrivacySettings(
      userId: json['user_id'] as String,
      showOnlineStatus: json['show_online_status'] as bool? ?? true,
      showLastSeen: json['show_last_seen'] as bool? ?? true,
      showBatteryLevel: json['show_battery_level'] as bool? ?? true,
      showActivity: json['show_activity'] as bool? ?? true,
      showConnectionType: json['show_connection_type'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'show_online_status': showOnlineStatus,
      'show_last_seen': showLastSeen,
      'show_battery_level': showBatteryLevel,
      'show_activity': showActivity,
      'show_connection_type': showConnectionType,
    };
  }

  PrivacySettings copyWith({
    String? userId,
    bool? showOnlineStatus,
    bool? showLastSeen,
    bool? showBatteryLevel,
    bool? showActivity,
    bool? showConnectionType,
  }) {
    return PrivacySettings(
      userId: userId ?? this.userId,
      showOnlineStatus: showOnlineStatus ?? this.showOnlineStatus,
      showLastSeen: showLastSeen ?? this.showLastSeen,
      showBatteryLevel: showBatteryLevel ?? this.showBatteryLevel,
      showActivity: showActivity ?? this.showActivity,
      showConnectionType: showConnectionType ?? this.showConnectionType,
    );
  }
}
