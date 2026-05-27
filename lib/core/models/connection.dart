enum ConnectionStatus { pending, accepted, rejected, blocked }

class Connection {
  final String id;
  final String requesterId;
  final String receiverId;
  final ConnectionStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? requesterProfile;
  final Map<String, dynamic>? receiverProfile;

  const Connection({
    required this.id,
    required this.requesterId,
    required this.receiverId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.requesterProfile,
    this.receiverProfile,
  });

  factory Connection.fromJson(Map<String, dynamic> json) {
    return Connection(
      id: json['id'] as String,
      requesterId: json['requester_id'] as String,
      receiverId: json['receiver_id'] as String,
      status: ConnectionStatus.values.firstWhere(
        (e) => e.name == (json['status'] as String),
        orElse: () => ConnectionStatus.pending,
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      requesterProfile: json['requester_profile'] as Map<String, dynamic>?,
      receiverProfile: json['receiver_profile'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'requester_id': requesterId,
      'receiver_id': receiverId,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
