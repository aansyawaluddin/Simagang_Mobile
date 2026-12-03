import 'dart:io';
import 'package:dio/dio.dart';
import '../../../../core/api_client.dart';
import '../../../../core/constants.dart';
import '../../../../models/sharing_session.dart';

class SharingSessionService {
  final Dio _dio = ApiClient.instance;

  Future<List<SharingSession>> getSharingSessions() async {
    try {
      final response = await _dio.get(ApiConstants.sharingSessions);
      final data = response.data['data'] as List;
      return data.map((json) => SharingSession.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Gagal memuat Sharing Session: $e');
    }
  }

  Future<SharingSession> getSharingSessionDetail(int id) async {
    try {
      final response = await _dio.get('${ApiConstants.sharingSessions}/$id');
      return SharingSession.fromJson(response.data['data']);
    } catch (e) {
      throw Exception('Gagal memuat detail Sharing Session: $e');
    }
  }

  Future<SharingSession> updateMateri(
    int sessionId, {
    String? title,
    String? description,
    File? photo,
  }) async {
    try {
      final Map<String, dynamic> data = {};
      if (title != null) data['title'] = title;
      if (description != null) data['description'] = description;
      
      if (photo != null) {
        data['documentation_photo'] = await MultipartFile.fromFile(photo.path);
      }

      final formData = FormData.fromMap(data);
      
      final response = await _dio.post(
        '${ApiConstants.sharingSessions}/$sessionId/update-materi',
        data: formData,
      );
      
      return SharingSession.fromJson(response.data['data']);
    } catch (e) {
      throw Exception('Gagal memperbarui Sharing Session: $e');
    }
  }
}
