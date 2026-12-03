import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../shared/providers/user_scoped_provider.dart';
import '../data/logbook_service.dart';

class LogbookProvider extends ChangeNotifier with UserScopedProvider {
  final LogbookService _service = LogbookService();
  StreamSubscription? _syncSubscription;

  /// Jumlah logbook per halaman.
  static const int itemsPerPage = 10;

  List<dynamic> _logbooks = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isSaving = false;
  int _currentPage = 1;

  LogbookProvider() {
    // Draft offline dikirim otomatis saat koneksi kembali, lalu daftar dimuat ulang.
    _syncSubscription = _service.listenAndSync(onSynced: (_) {
      fetchLogbooks().catchError((_) {});
    });
  }

  List<dynamic> get logbooks => _logbooks;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isSaving => _isSaving;

  int get lastPage => _logbooks.isNotEmpty ? (_logbooks.length / itemsPerPage).ceil() : 1;
  int get currentPage => _currentPage.clamp(1, lastPage);

  List<dynamic> get paginatedLogbooks {
    final start = ((currentPage - 1) * itemsPerPage).clamp(0, _logbooks.length);
    final end = (start + itemsPerPage).clamp(0, _logbooks.length);
    return _logbooks.sublist(start, end);
  }

  void goToPage(int page) {
    final target = page.clamp(1, lastPage);
    if (target == currentPage) return;
    _currentPage = target;
    notifyListeners();
  }

  /// Melempar error agar halaman bisa menampilkan SnackBar.
  Future<void> fetchLogbooks() async {
    final scopeAtStart = scope;
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _service.getLogbooks();
      if (isStale(scopeAtStart)) return;
      _logbooks = data['data'] ?? [];
      _currentPage = 1;
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        _hasLoaded = true;
        notifyListeners();
      }
    }
  }

  /// Simpan logbook baru (atau sebagai draft jika offline) / perbarui logbook
  /// yang ada. Mengembalikan pesan untuk ditampilkan ke user.
  Future<String> saveLogbook({
    int? id,
    required String date,
    required String activity,
    String? photoPath,
  }) async {
    final scopeAtStart = scope;
    _isSaving = true;
    notifyListeners();
    try {
      final String message;
      if (id != null) {
        await _service.updateLogbook(id, date, activity, photoPath: photoPath);
        message = 'Logbook berhasil diperbarui';
      } else {
        message = await _service.saveLogbook(date, activity, photoPath: photoPath);
      }
      if (!isStale(scopeAtStart)) unawaited(fetchLogbooks().catchError((_) {}));
      return message;
    } finally {
      if (!isStale(scopeAtStart)) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  Future<void> deleteLogbook(int id) async {
    final scopeAtStart = scope;
    _isLoading = true;
    notifyListeners();
    try {
      await _service.deleteLogbook(id);
    } catch (_) {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
      rethrow;
    }
    // Penghapusan sudah berhasil; gagal memuat ulang tidak dianggap gagal hapus.
    if (!isStale(scopeAtStart)) await fetchLogbooks().catchError((_) {});
  }

  @override
  void reset() {
    _logbooks = [];
    _isLoading = false;
    _hasLoaded = false;
    _isSaving = false;
    _currentPage = 1;
  }

  @override
  void dispose() {
    _syncSubscription?.cancel();
    super.dispose();
  }
}
