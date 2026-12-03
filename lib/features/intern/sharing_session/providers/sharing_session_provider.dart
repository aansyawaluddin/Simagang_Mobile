import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../../../models/sharing_session.dart';
import '../../../../shared/providers/user_scoped_provider.dart';
import '../data/sharing_session_service.dart';

class SharingSessionProvider extends ChangeNotifier with UserScopedProvider {
  final SharingSessionService _service = SharingSessionService();

  /// Jumlah minggu per halaman.
  static const int weeksPerPage = 2;

  List<SharingSession> _sessions = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;
  int _currentPage = 1;
  bool _isSaving = false;
  Future<void>? _inFlight;

  List<SharingSession> get sessions => _sessions;
  bool get isLoading => _isLoading;

  /// Sudah pernah berhasil/selesai memuat setidaknya sekali.
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;
  bool get isSaving => _isSaving;

  // ---------------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------------

  /// Muat daftar sesi. Jika sedang memuat, pemanggil kedua menunggu request
  /// yang sama (dashboard dan halaman Sharing memuat bersamaan saat start).
  /// Melempar error agar pemanggil bisa menampilkan pesan.
  Future<void> fetchSessions() {
    return _inFlight ??= _fetch().whenComplete(() => _inFlight = null);
  }

  Future<void> _fetch() async {
    final scopeAtStart = scope;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final sessions = await _service.getSharingSessions();
      if (isStale(scopeAtStart)) return;
      _sessions = sessions;
      _currentPage = 1;
    } catch (e) {
      if (isStale(scopeAtStart)) return;
      _error = e.toString();
      rethrow;
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        _hasLoaded = true;
        notifyListeners();
      }
    }
  }

  SharingSession? sessionById(int id) {
    for (final s in _sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Simpan materi (pemateri) dan/atau foto dokumentasi (moderator).
  Future<SharingSession> updateMateri(
    SharingSession session, {
    String? title,
    String? description,
    File? photo,
  }) async {
    final scopeAtStart = scope;
    _isSaving = true;
    notifyListeners();
    try {
      final updated = await _service.updateMateri(
        session.id,
        title: title,
        description: description,
        photo: photo,
      );
      if (!isStale(scopeAtStart)) {
        _sessions = [
          for (final s in _sessions) s.id == updated.id ? updated : s,
        ];
      }
      return updated;
    } finally {
      if (!isStale(scopeAtStart)) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Peringatan narasumber (dipakai di Dashboard)
  // ---------------------------------------------------------------------------

  /// Sesi mendatang (hari ini atau setelahnya) di mana user adalah pemateri
  /// tetapi materinya belum lengkap.
  SharingSession? get incompleteSpeakerSession {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);

    for (final session in _sessions) {
      if (!session.isSpeaker) continue;

      DateTime? sDate;
      try {
        if (session.sessionDate != null) {
          sDate = DateTime.parse(session.sessionDate!.replaceAll(RegExp(r'[Zz]$'), ''));
        }
      } catch (_) {}
      if (sDate == null) continue;

      final sessionDateOnly = DateTime(sDate.year, sDate.month, sDate.day);
      if (sessionDateOnly.isBefore(todayOnly)) continue;

      final isMaterialEmpty = (session.title == null ||
              session.title!.trim().isEmpty ||
              session.title == 'Materi Belum Diisi') ||
          (session.description == null || session.description!.trim().isEmpty) ||
          session.materialStatus != 'lengkap';
      if (isMaterialEmpty) return session;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Pengelompokan per minggu & pagination
  // ---------------------------------------------------------------------------

  /// Sesi dikelompokkan per minggu (key = hari Senin), minggu terbaru dulu.
  Map<DateTime, List<SharingSession>> get groupedByWeek {
    final Map<DateTime, List<SharingSession>> groups = {};
    for (final session in _sessions) {
      DateTime date;
      try {
        date = session.sessionDate != null ? DateTime.parse(session.sessionDate!) : DateTime.now();
      } catch (_) {
        date = DateTime.now();
      }
      final monday = DateTime(date.year, date.month, date.day).subtract(Duration(days: date.weekday - 1));
      groups.putIfAbsent(monday, () => []).add(session);
    }

    final sortedKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    final Map<DateTime, List<SharingSession>> sortedGroups = {};
    for (final key in sortedKeys) {
      groups[key]!.sort((a, b) => (a.sessionDate ?? '').compareTo(b.sessionDate ?? ''));
      sortedGroups[key] = groups[key]!;
    }
    return sortedGroups;
  }

  int get lastPage {
    final totalWeeks = groupedByWeek.length;
    return totalWeeks > 0 ? (totalWeeks / weeksPerPage).ceil() : 1;
  }

  int get currentPage => _currentPage.clamp(1, lastPage);

  /// Hari Senin dari minggu-minggu yang tampil di halaman aktif.
  List<DateTime> get pageWeekKeys {
    final keys = groupedByWeek.keys.toList();
    final start = ((currentPage - 1) * weeksPerPage).clamp(0, keys.length);
    final end = (start + weeksPerPage).clamp(0, keys.length);
    return keys.sublist(start, end);
  }

  void goToPage(int page) {
    final target = page.clamp(1, lastPage);
    if (target == currentPage) return;
    _currentPage = target;
    notifyListeners();
  }

  @override
  void reset() {
    _sessions = [];
    _isLoading = false;
    _hasLoaded = false;
    _error = null;
    _currentPage = 1;
    _isSaving = false;
    _inFlight = null;
  }
}
