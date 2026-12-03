import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/home_widget_service.dart';
import '../../../../core/notification_service.dart';
import '../../../../shared/providers/user_scoped_provider.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../data/attendance_service.dart';

/// Absensi hari ini, check-in/check-out, dan ringkasan kehadiran (Dashboard).
class AttendanceProvider extends ChangeNotifier with UserScopedProvider {
  final AttendanceService _service = AttendanceService();

  Map<String, dynamic>? _todayData;
  Map<String, dynamic> _historySummary = {};
  bool _isLoading = false;
  bool _hasError = false;

  /// Response mentah `/attendance/today`: `data`, `is_holiday`, `server_time`.
  Map<String, dynamic>? get todayData => _todayData;

  /// Ringkasan hadir/sakit/izin/alfa dari halaman pertama riwayat.
  Map<String, dynamic> get historySummary => _historySummary;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  Map<String, dynamic>? get _today => _todayData?['data'] as Map<String, dynamic>?;
  bool get isHoliday => _todayData?['is_holiday'] == true;
  bool get hasCheckedIn => _today?['check_in'] != null;
  bool get hasCheckedOut => _today?['check_out'] != null;

  Future<void> loadTodayAttendance() async {
    final scopeAtStart = scope;
    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      final data = await _service.getTodayAttendance();
      Map<String, dynamic>? summary;
      try {
        final historyData = await _service.getHistory(page: 1);
        summary = historyData['summary'];
      } catch (_) {}
      if (isStale(scopeAtStart)) return;

      _todayData = data;
      if (summary != null) _historySummary = summary;
      notifyListeners();

      await _updateHomeWidget();
      await _updateCheckInReminder();
    } catch (e) {
      if (!isStale(scopeAtStart)) _hasError = true;
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Check-in (membuka kamera untuk selfie). Melempar error jika gagal
  /// atau foto dibatalkan.
  Future<void> checkIn({required String status, String? note}) async {
    await _submit(() => _service.checkIn(status: status, note: note));
  }

  /// Check-out (membuka kamera untuk selfie). Melempar error jika gagal
  /// atau foto dibatalkan.
  Future<void> checkOut() async {
    await _submit(_service.checkOut);
  }

  Future<void> _submit(Future<void> Function() action) async {
    final scopeAtStart = scope;
    _isLoading = true;
    notifyListeners();
    try {
      await action();
    } catch (_) {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
      rethrow;
    }
    // Tidak di-await supaya pesan sukses langsung tampil; tombol tetap
    // menampilkan loading sampai data hari ini selesai dimuat ulang.
    if (!isStale(scopeAtStart)) unawaited(loadTodayAttendance());
  }

  /// Perbarui widget di layar utama Android.
  Future<void> _updateHomeWidget() async {
    try {
      await HomeWidgetService.updateWidget(
        hasCheckedIn: hasCheckedIn,
        hasCheckedOut: hasCheckedOut,
        isHoliday: isHoliday,
        checkInTime: hasCheckedIn ? formatToWita(_today!['check_in']) : null,
        checkOutTime: hasCheckedOut ? formatToWita(_today!['check_out']) : null,
      );
    } catch (e) {
      // Abaikan jika widget gagal diupdate
    }
  }

  /// Jadwalkan pengingat check-in jika belum absen, batalkan jika sudah.
  Future<void> _updateCheckInReminder() async {
    try {
      if (!hasCheckedIn) {
        await NotificationService.scheduleDailyCheckInReminder();
      } else {
        await NotificationService.cancelCheckInReminder();
      }
    } catch (e) {
      // Notifikasi gagal tidak menghalangi fungsi utama
    }
  }

  @override
  void reset() {
    _todayData = null;
    _historySummary = {};
    _isLoading = false;
    _hasError = false;
  }
}
