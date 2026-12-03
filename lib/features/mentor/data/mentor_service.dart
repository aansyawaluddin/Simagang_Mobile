import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';

/// Endpoint API khusus mentor (`/api/mentor/...`).
class MentorService {
  final Dio _dio = ApiClient.instance;

  /// Buang filter kosong supaya tidak terkirim sebagai `?status=`.
  Map<String, dynamic> _clean(Map<String, dynamic> query) {
    return Map.fromEntries(query.entries.where((e) => e.value != null && e.value.toString().isNotEmpty));
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, dynamic> query = const {}]) async {
    final response = await _dio.get(path, queryParameters: _clean(query));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> data) async {
    final response = await _dio.post(path, data: data);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> dashboard() => _get(ApiConstants.mentorDashboard);

  Future<Map<String, dynamic>> interns(Map<String, dynamic> query) => _get(ApiConstants.mentorInterns, query);

  Future<Map<String, dynamic>> internDetail(int id) => _get('${ApiConstants.mentorInterns}/$id');

  Future<Map<String, dynamic>> attendances(Map<String, dynamic> query) => _get(ApiConstants.mentorAttendances, query);

  Future<Map<String, dynamic>> logbooks(Map<String, dynamic> query) => _get(ApiConstants.mentorLogbooks, query);

  Future<Map<String, dynamic>> logbookDetail(int id) => _get('${ApiConstants.mentorLogbooks}/$id');

  Future<Map<String, dynamic>> commentLogbook(int id, String comment) =>
      _post('${ApiConstants.mentorLogbooks}/$id/comment', {'comment': comment});

  Future<Map<String, dynamic>> approveLogbook(int id, {String? note}) =>
      _post('${ApiConstants.mentorLogbooks}/$id/approve', {if (note != null && note.isNotEmpty) 'note': note});

  Future<Map<String, dynamic>> microSkills(Map<String, dynamic> query) => _get(ApiConstants.mentorMicroSkills, query);

  Future<Map<String, dynamic>> microSkillDetail(int id, {int page = 1}) =>
      _get('${ApiConstants.mentorMicroSkills}/$id', {'page': page});

  Future<Map<String, dynamic>> leaderboard(Map<String, dynamic> query) =>
      _get('${ApiConstants.mentorMicroSkills}/leaderboard', query);

  Future<Map<String, dynamic>> reports(Map<String, dynamic> query) => _get(ApiConstants.mentorReports, query);

  Future<Map<String, dynamic>> reportDetail(int id) => _get('${ApiConstants.mentorReports}/$id');

  Future<Map<String, dynamic>> gradeReport(int id, int score, {String? note}) =>
      _post('${ApiConstants.mentorReports}/$id/grade', {
        'score': score,
        if (note != null && note.isNotEmpty) 'mentor_note': note,
      });

  /// Unduh berkas laporan sebagai bytes (butuh token, jadi tidak lewat browser).
  Future<List<int>> downloadReportFile(int id, String path) async {
    final response = await _dio.get<List<int>>(
      '${ApiConstants.mentorReports}/$id/download',
      queryParameters: {'path': path},
      options: Options(responseType: ResponseType.bytes, receiveTimeout: const Duration(minutes: 5)),
    );
    return response.data ?? const [];
  }

  /// Ambil pesan error yang ramah dari respons server.
  static String errorMessage(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) return data['message'].toString();
      if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
        return 'Koneksi ke server terlalu lama. Coba lagi.';
      }
      if (e.type == DioExceptionType.connectionError) return 'Tidak dapat terhubung ke server.';
      return 'Terjadi kesalahan (${e.response?.statusCode ?? '-'}).';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }
}
