import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/storage.dart';
import '../../../core/constants.dart';

class AuthService {
  final Dio _dio = ApiClient.instance;

  Future<Map<String, dynamic>> login(String email, String password) async {
    // Clear any stale tokens BEFORE login attempt
    await AppStorage.clearAll();

    // Make login request WITHOUT Authorization header
    final response = await _dio.post(
      ApiConstants.login,
      data: {
        'email': email,
        'password': password,
      },
      options: Options(
        headers: {
          'Authorization': null, // Explicitly remove any token
        },
      ),
    );

    final token = response.data['token'] as String;
    await AppStorage.saveToken(token);

    final user = response.data['user'] as Map<String, dynamic>? ??
        response.data['data'] as Map<String, dynamic>? ??
        response.data;
    await AppStorage.saveUser(jsonEncode(user));
    return user as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get(ApiConstants.profile);
    final user = response.data['user'] as Map<String, dynamic>? ??
        response.data['data'] as Map<String, dynamic>? ??
        response.data;
    await AppStorage.saveUser(jsonEncode(user));
    return user as Map<String, dynamic>;
  }
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await _dio.post(ApiConstants.updateProfile, data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> updatePhoto(FormData formData) async {
    final response = await _dio.post(ApiConstants.updatePhoto, data: formData);
    return response.data;
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiConstants.logout);
    } catch (e) {
      // Ignore errors during logout (e.g., token already invalid)
    } finally {
      await AppStorage.clearAll();
    }
  }
}
