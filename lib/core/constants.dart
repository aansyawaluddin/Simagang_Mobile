import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConstants {
  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'https://simagang.bblsdmkomdigimks.id/api';
  static String get storageUrl => baseUrl.replaceAll(RegExp(r'/api$'), '/storage');
  static const String login = '/login';
  static const String logout = '/logout';
  static const String profile = '/profile';
  static const String updateProfile = '/profile/update';
  static const String updatePhoto = '/profile/update-photo';
  static const String fcmToken = '/profile/fcm-token';
  static const String checkIn = '/attendance/check-in';
  static const String checkOut = '/attendance/check-out';
  static const String todayAttendance = '/attendance/today';
  static const String attendanceHistory = '/attendance/history';
  static const String logbooks = '/logbooks';
  static const String microSkills = '/micro-skills';
  static const String sharingSessions = '/sharing-sessions';
  static const String publicChatMessages = '/public-chat/messages';
  static const String realtimeConfig = '/realtime/config';
  static const String workspace = '/workspace';
  static const String broadcastingAuth = '/broadcasting/auth';

  // Mentor
  static const String mentorDashboard = '/mentor/dashboard';
  static const String mentorInterns = '/mentor/interns';
  static const String mentorAttendances = '/mentor/attendances';
  static const String mentorAttendancePhoto = '/mentor/attendance/photo';
  static const String mentorLogbooks = '/mentor/logbooks';
  static const String mentorLogbookPhoto = '/mentor/logbooks/photo';
  static const String mentorMicroSkills = '/mentor/micro-skills';
  static const String mentorMicroSkillPhoto = '/mentor/micro-skills/photo';
  static const String mentorReports = '/mentor/reports';

  static String secureUrl(String url) {
    if (baseUrl.startsWith('https://') && url.startsWith('http://')) {
      return 'https://${url.substring('http://'.length)}';
    }
    return url;
  }
}

class StorageKeys {
  static const String token = 'api_token';
  static const String userId = 'user_id';
  static const String userName = 'user_name';
}
