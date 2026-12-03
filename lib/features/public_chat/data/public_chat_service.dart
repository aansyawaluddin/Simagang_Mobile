import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';
import 'public_chat_message.dart';

/// Hasil satu kali ambil pesan: pesan baru, seluruh sematan aktif, dan hitungan.
class PublicChatSnapshot {
  final List<PublicChatMessage> messages;
  final List<PublicChatMessage> pins;
  final int online;
  final int unread;

  const PublicChatSnapshot({required this.messages, required this.pins, required this.online, required this.unread});
}

/// Endpoint Chat Publik (`/api/public-chat/messages`), dipakai intern dan mentor.
class PublicChatService {
  final Dio _dio = ApiClient.instance;

  static List<PublicChatMessage> _list(dynamic data) => [
        for (final item in (data as List? ?? const []))
          PublicChatMessage.fromJson(Map<String, dynamic>.from(item as Map)),
      ];

  /// Tanpa [after]: 50 pesan terakhir. Dengan [after]: hanya pesan setelah id itu.
  /// [viewing] menandai semua pesan sudah dibaca.
  Future<PublicChatSnapshot> fetch({int? after, bool viewing = false}) async {
    final response = await _dio.get(ApiConstants.publicChatMessages, queryParameters: {
      if (after != null) 'after': after,
      if (viewing) 'viewing': 1,
    });
    final data = Map<String, dynamic>.from(response.data as Map);
    return PublicChatSnapshot(
      messages: _list(data['messages']),
      pins: _list(data['pins']),
      online: (data['online'] as num?)?.toInt() ?? 0,
      unread: (data['unread'] as num?)?.toInt() ?? 0,
    );
  }

  /// [pinDays] (7 atau 30) mengirim pesan sebagai pengumuman; khusus mentor.
  Future<PublicChatMessage> send(String text, {int? pinDays}) async {
    final response = await _dio.post(ApiConstants.publicChatMessages, data: {
      'text': text,
      if (pinDays != null) 'pin_days': pinDays,
    });
    return PublicChatMessage.fromJson(Map<String, dynamic>.from(response.data['message'] as Map));
  }

  Future<List<PublicChatMessage>> pin(int id, int days) async {
    final response = await _dio.post('${ApiConstants.publicChatMessages}/$id/pin', data: {'days': days});
    return _list(response.data['pins']);
  }

  Future<List<PublicChatMessage>> unpin(int id) async {
    final response = await _dio.delete('${ApiConstants.publicChatMessages}/$id/pin');
    return _list(response.data['pins']);
  }

  /// Pesan error yang ramah dari respons server (validasi, bungkam, terlalu cepat).
  static String errorMessage(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        final errors = data['errors'];
        if (errors is Map && errors.isNotEmpty) {
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) return first.first.toString();
        }
        if (data['message'] != null) return data['message'].toString();
      }
      if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
        return 'Koneksi ke server terlalu lama. Coba lagi.';
      }
      if (e.type == DioExceptionType.connectionError) return 'Tidak dapat terhubung ke server.';
      return 'Terjadi kesalahan (${e.response?.statusCode ?? '-'}).';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }
}
