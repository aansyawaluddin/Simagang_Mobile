/// Satu pesan Chat Publik. Bentuk JSON: `docs/public-chat-backend.md` di backend.
class PublicChatMessage {
  final int id;
  final int userId;
  final String name;

  /// Peran tampilan: admin, mentor, intern, institusi, industri.
  final String role;
  final String text;
  final DateTime sentAt;
  final DateTime? pinnedAt;
  final DateTime? pinnedUntil;

  const PublicChatMessage({
    required this.id,
    required this.userId,
    required this.name,
    required this.role,
    required this.text,
    required this.sentAt,
    this.pinnedAt,
    this.pinnedUntil,
  });

  bool get isPinned => pinnedUntil != null && pinnedUntil!.isAfter(DateTime.now());

  String get roleLabel => switch (role) {
        'admin' => 'Admin',
        'mentor' => 'Mentor',
        'institusi' => 'Institusi',
        'industri' => 'Industri',
        _ => 'Peserta',
      };

  static DateTime? _time(dynamic ms) {
    final value = ms is num ? ms.toInt() : int.tryParse('${ms ?? ''}');
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  factory PublicChatMessage.fromJson(Map<String, dynamic> json) {
    return PublicChatMessage(
      id: int.tryParse('${json['id']}') ?? 0,
      userId: int.tryParse('${json['uid']}') ?? 0,
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'intern',
      text: json['text']?.toString() ?? '',
      sentAt: _time(json['ts']) ?? DateTime.now(),
      pinnedAt: _time(json['pinned_at']),
      pinnedUntil: _time(json['pinned_until']),
    );
  }
}
