class PresenceStatus {
  final String userId;
  final bool isOnline;
  final DateTime? lastSeen;
  final int? batteryLevel;
  final bool? isCharging;
  final String? currentActivity;
  final String? connectionType;
  final DateTime updatedAt;

  const PresenceStatus({
    required this.userId,
    required this.isOnline,
    this.lastSeen,
    this.batteryLevel,
    this.isCharging,
    this.currentActivity,
    this.connectionType,
    required this.updatedAt,
  });

  factory PresenceStatus.fromJson(Map<String, dynamic> json) {
    return PresenceStatus(
      userId: json['user_id'] as String,
      isOnline: json['is_online'] as bool? ?? false,
      lastSeen: json['last_seen'] != null ? DateTime.parse(json['last_seen'] as String) : null,
      batteryLevel: json['battery_level'] as int?,
      isCharging: json['is_charging'] as bool?,
      currentActivity: json['current_activity'] as String?,
      connectionType: json['connection_type'] as String?,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'is_online': isOnline,
      'last_seen': lastSeen?.toIso8601String(),
      'battery_level': batteryLevel,
      'is_charging': isCharging,
      'current_activity': currentActivity,
      'connection_type': connectionType,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  PresenceStatus copyWith({
    String? userId,
    bool? isOnline,
    DateTime? lastSeen,
    int? batteryLevel,
    bool? isCharging,
    String? currentActivity,
    String? connectionType,
    DateTime? updatedAt,
  }) {
    return PresenceStatus(
      userId: userId ?? this.userId,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isCharging: isCharging ?? this.isCharging,
      currentActivity: currentActivity ?? this.currentActivity,
      connectionType: connectionType ?? this.connectionType,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
