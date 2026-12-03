import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../core/storage.dart';
import '../data/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isCheckingSession = true;
  Map<String, dynamic>? _user;
  String? _token;

  bool get isLoading => _isLoading;

  /// True hanya saat sesi tersimpan dicek ketika aplikasi dibuka (layar splash).
  /// Sengaja terpisah dari [isLoading] supaya proses login tidak menutup halaman login.
  bool get isCheckingSession => _isCheckingSession;

  /// True saat update profil / foto sedang berjalan.
  bool get isSaving => _isSaving;
  Map<String, dynamic>? get user => _user;
  bool get isAuthenticated => _user != null;

  /// Token API untuk memuat gambar yang butuh header Authorization.
  String? get token => _token;

  Map<String, dynamic>? get internData =>
      _user?['intern_data'] is Map ? Map<String, dynamic>.from(_user!['intern_data']) : null;

  Map<String, dynamic>? get mentorData =>
      _user?['mentor_data'] is Map ? Map<String, dynamic>.from(_user!['mentor_data']) : null;

  /// Peran akun dari server: 'intern' atau 'mentor'.
  String get role => _user?['role']?.toString() ?? 'intern';
  bool get isMentor => role == 'mentor';

  /// Data profil sesuai peran (telepon, foto, dll.).
  Map<String, dynamic>? get profileData => isMentor ? mentorData : internData;

  /// URL foto profil, atau avatar inisial jika belum ada foto.
  String avatarUrl({String fallbackName = 'Peserta'}) {
    final photoPath = profileData?['photo_path'];
    if (photoPath != null) return '${ApiConstants.storageUrl}/$photoPath';
    return 'https://ui-avatars.com/api/?name=${_user?['name'] ?? fallbackName}&background=random';
  }

  bool get isInternActive {
    if (_user == null) return false;

    final List<Map<dynamic, dynamic>> mapsToCheck = [];
    if (_user is Map) mapsToCheck.add(_user!);
    if (_user?['intern_data'] is Map) mapsToCheck.add(_user!['intern_data'] as Map);
    if (_user?['intern'] is Map) mapsToCheck.add(_user!['intern'] as Map);
    if (_user?['data'] is Map) mapsToCheck.add(_user!['data'] as Map);

    for (final map in mapsToCheck) {
      final keysToCheck = ['status', 'is_active', 'status_magang', 'status_aktif', 'active', 'state'];
      for (final key in keysToCheck) {
        if (map.containsKey(key) && map[key] != null) {
          final val = map[key];
          if (val is bool && val == false) return false;
          if (val is num && val == 0) return false;
          final strVal = val.toString().trim().toLowerCase();
          final inactiveStrings = [
            'tidak aktif',
            'tidak_aktif',
            'tidakaktif',
            'inactive',
            'non-aktif',
            'nonaktif',
            'non_aktif',
            'selesai',
            'lulus',
            'berakhir',
            'berhenti',
            'diberhentikan',
            'alumni',
            'off',
            '0',
            'false',
          ];
          if (inactiveStrings.contains(strVal)) {
            return false;
          }
        }
      }
    }

    for (final map in mapsToCheck) {
      if (map.containsKey('status') && map['status'] != null) {
        final strVal = map['status'].toString().trim().toLowerCase();
        final activeStrings = ['aktif', 'active', '1', 'true', 'ongoing', 'berlangsung', 'magang', 'hadir'];
        if (strVal.isNotEmpty && !activeStrings.contains(strVal)) {
          return false;
        }
      }
    }

    return true;
  }

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    final isLoggedIn = await AppStorage.isLoggedIn();
    if (isLoggedIn) {
      _token = await AppStorage.getToken();

      // Load cached user instantly
      final userJson = await AppStorage.getUser();
      if (userJson != null) {
        try {
          _user = jsonDecode(userJson);
        } catch (e) {
          _user = null;
        }
      }

      // Try fetching fresh data
      try {
        _user = await _authService.getProfile();
      } catch (e) {
        // If it's explicitly 401 Unauthorized, log out.
        // Otherwise, keep the cached _user (ignore network error).
        if (e is DioException && e.response?.statusCode == 401) {
          await AppStorage.clearAll();
          _user = null;
          _token = null;
        }
      }
    }

    _isLoading = false;
    _isCheckingSession = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Step 1: Login and get token
      final loginUser = await _authService.login(email, password);
      _token = await AppStorage.getToken();

      // Step 2: Try to get full profile, but don't fail if this step errors
      try {
        _user = await _authService.getProfile();
      } catch (_) {
        // If profile fetch fails, use the basic user data from login
        _user = loginUser;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception(e.response?.data['message'] ?? 'Email atau password salah');
      }
      throw Exception(e.response?.data['message'] ?? 'Terjadi kesalahan pada server');
    } catch (e) {
      throw Exception('Terjadi kesalahan: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _token = null;
    notifyListeners();
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    _isSaving = true;
    notifyListeners();

    try {
      await _authService.updateProfile(data);
      // Refresh profile
      _user = await _authService.getProfile();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> updatePhoto(FormData formData) async {
    _isSaving = true;
    notifyListeners();

    try {
      await _authService.updatePhoto(formData);
      // Refresh profile
      _user = await _authService.getProfile();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearLocalAuth() {
    _user = null;
    _token = null;
    notifyListeners();
  }
}
