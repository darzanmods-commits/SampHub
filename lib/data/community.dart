/// Pengumuman admin yang tampil di inbox.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.description,
    required this.author,
    required this.createdAt,
    required this.expiresAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) => Announcement(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    author: json['author'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    expiresAt: DateTime.parse(json['expires_at'] as String).toLocal(),
  );

  final String id;
  final String title;
  final String description;
  final String author;
  final DateTime createdAt;
  final DateTime expiresAt;
}

/// Perangkat pengguna, hanya terlihat oleh developer.
class DeviceEntry {
  const DeviceEntry({
    required this.id,
    required this.model,
    required this.appVersion,
    required this.lastSeen,
    this.username,
    this.blocked = false,
    this.reason,
  });

  factory DeviceEntry.fromJson(Map<String, dynamic> json) => DeviceEntry(
    id: json['id'] as String,
    model: json['model'] as String,
    appVersion: json['app_version'] as String,
    username: json['username'] as String?,
    lastSeen: DateTime.parse(json['last_seen'] as String).toLocal(),
    blocked: json['blocked'] as bool,
    reason: json['reason'] as String?,
  );

  final String id;
  final String model;
  final String appVersion;
  final String? username;
  final DateTime lastSeen;
  final bool blocked;
  final String? reason;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        id.toLowerCase().contains(q) ||
        model.toLowerCase().contains(q) ||
        (username?.toLowerCase().contains(q) ?? false);
  }
}
