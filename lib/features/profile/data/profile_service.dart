import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';

class ProfileService {
  final Dio _dio = ApiClient.instance;

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get(ApiConstants.profile);
    return response.data as Map<String, dynamic>;
  }

  Future<void> updateFcmToken(String token) async {
    await _dio.post(ApiConstants.fcmToken, data: {
      'fcm_token': token,
    });
  }
}
