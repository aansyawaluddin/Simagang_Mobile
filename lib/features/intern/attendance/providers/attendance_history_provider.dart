import 'package:flutter/foundation.dart';
import '../../../../shared/providers/user_scoped_provider.dart';
import '../data/attendance_service.dart';

/// Riwayat absensi dengan pagination dari server.
class AttendanceHistoryProvider extends ChangeNotifier with UserScopedProvider {
  final AttendanceService _service = AttendanceService();

  List<dynamic> _records = [];
  Map<String, dynamic> _meta = {};
  Map<String, dynamic> _summary = {};
  int _currentPage = 1;
  bool _isLoading = false;

  List<dynamic> get records => _records;
  Map<String, dynamic> get summary => _summary;
  int get currentPage => _currentPage;
  int get lastPage => (_meta['last_page'] as int?) ?? 1;
  bool get isLoading => _isLoading;

  /// Muat halaman [page] (default: halaman aktif). Melempar error agar
  /// halaman bisa menampilkan SnackBar.
  Future<void> fetchHistory({int? page}) async {
    final scopeAtStart = scope;
    if (page != null) _currentPage = page;
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _service.getHistory(page: _currentPage);
      if (isStale(scopeAtStart)) return;
      _records = response['data'] ?? [];
      _meta = response['meta'] ?? {};
      _summary = response['summary'] ?? {};
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Pindah halaman lalu muat datanya. Mengabaikan halaman di luar jangkauan.
  Future<void> goToPage(int page) async {
    if (page < 1 || page > lastPage || page == _currentPage) return;
    await fetchHistory(page: page);
  }

  @override
  void reset() {
    _records = [];
    _meta = {};
    _summary = {};
    _currentPage = 1;
    _isLoading = false;
  }
}
