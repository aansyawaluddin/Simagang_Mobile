import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/api_client.dart';
import '../../../../core/constants.dart';
import '../../../../core/notification_service.dart';

class AttendanceService {
  final Dio _dio = ApiClient.instance;
  final ImagePicker _picker = ImagePicker();

  Future<Map<String, dynamic>> getTodayAttendance() async {
    try {
      final response = await _dio.get(ApiConstants.todayAttendance);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw Exception('Terlalu banyak permintaan. Silakan coba beberapa saat lagi.');
      }
      if (e.response?.data != null && e.response?.data['message'] != null) {
        throw Exception(e.response?.data['message']);
      }
      throw Exception('Gagal memuat absensi hari ini.');
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<Map<String, dynamic>> checkIn({
    required String status,
    String? note,
  }) async {
    try {
      final Map<String, dynamic> data = {'status': status};

      if (note != null && note.isNotEmpty) {
        data['note'] = note;
      }

      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (photo == null) throw Exception('Foto dibatalkan');
      data['photo'] = await MultipartFile.fromFile(
        photo.path,
        filename: photo.name,
      );

      final formData = FormData.fromMap(data);

      final response = await _dio.post(ApiConstants.checkIn, data: formData);

      // Batalkan pengingat karena sudah absen
      try {
        await NotificationService.cancelCheckInReminder();
      } catch (_) {}

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      if (e.response?.data != null && e.response?.data['message'] != null) {
        throw Exception(e.response?.data['message']);
      }
      throw Exception('Terjadi kesalahan jaringan atau server.');
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<Map<String, dynamic>> checkOut() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (photo == null) throw Exception('Foto dibatalkan');

      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(photo.path, filename: photo.name),
      });

      final response = await _dio.post(ApiConstants.checkOut, data: formData);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      if (e.response?.data != null && e.response?.data['message'] != null) {
        throw Exception(e.response?.data['message']);
      }
      throw Exception('Terjadi kesalahan jaringan atau server.');
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<dynamic> getHistory({int page = 1}) async {
    try {
      final response = await _dio.get(
        ApiConstants.attendanceHistory,
        queryParameters: {'page': page},
      );
      return response.data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw Exception('Terlalu banyak permintaan (Rate limit). Silakan tunggu beberapa saat lagi.');
      }
      if (e.response?.data != null && e.response?.data['message'] != null) {
        throw Exception(e.response?.data['message']);
      }
      throw Exception('Gagal memuat riwayat absensi.');
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }
}
