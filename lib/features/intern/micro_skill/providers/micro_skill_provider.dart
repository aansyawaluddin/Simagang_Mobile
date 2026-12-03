import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../shared/providers/user_scoped_provider.dart';
import '../data/micro_skill_service.dart';

class MicroSkillProvider extends ChangeNotifier with UserScopedProvider {
  final MicroSkillService _service = MicroSkillService();

  /// Key SharedPreferences untuk rekomendasi yang ditandai selesai.
  static const String _hiddenKey = 'hidden_micro_skills';

  /// Jumlah tugas per halaman.
  static const int itemsPerPage = 5;

  List<dynamic> _skills = [];
  List<dynamic> _allRecommendations = [];
  List<String> _hiddenTitles = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isSaving = false;
  int _currentPage = 1;

  List<dynamic> get skills => _skills;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isSaving => _isSaving;

  /// Semua rekomendasi dari server (termasuk yang sudah ditandai selesai).
  List<dynamic> get allRecommendations => _allRecommendations;

  /// Rekomendasi yang belum ditandai selesai.
  List<dynamic> get recommendations =>
      _allRecommendations.where((r) => !_hiddenTitles.contains(r['judul_micro'])).toList();

  /// Judul rekomendasi untuk pilihan dropdown di form tugas.
  List<String> get availableTitles => _allRecommendations
      .map<String>((r) => r['judul_micro']?.toString() ?? '')
      .where((s) => s.isNotEmpty)
      .toList();

  bool isRecommendationDone(String title) => _hiddenTitles.contains(title);

  // ---------------------------------------------------------------------------
  // Pagination
  // ---------------------------------------------------------------------------

  int get lastPage => _skills.isNotEmpty ? (_skills.length / itemsPerPage).ceil() : 1;
  int get currentPage => _currentPage.clamp(1, lastPage);

  List<dynamic> get paginatedSkills {
    final start = ((currentPage - 1) * itemsPerPage).clamp(0, _skills.length);
    final end = (start + itemsPerPage).clamp(0, _skills.length);
    return _skills.sublist(start, end);
  }

  void goToPage(int page) {
    final target = page.clamp(1, lastPage);
    if (target == currentPage) return;
    _currentPage = target;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------------

  /// Melempar error agar halaman bisa menampilkan SnackBar.
  Future<void> fetchSkills() async {
    final scopeAtStart = scope;
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _service.getSubmissions();
      final prefs = await SharedPreferences.getInstance();
      if (isStale(scopeAtStart)) return;
      _hiddenTitles = prefs.getStringList(_hiddenKey) ?? [];
      _skills = data['data'] != null ? (data['data']['submissions'] ?? []) : [];
      _allRecommendations = data['data'] != null ? (data['data']['recommendations'] ?? []) : [];
      _currentPage = 1;
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        _hasLoaded = true;
        notifyListeners();
      }
    }
  }

  /// Kirim tugas baru, atau perbarui tugas jika [id] diisi.
  Future<void> saveSkill({
    int? id,
    required String title,
    required String description,
    PlatformFile? evidence,
  }) async {
    final scopeAtStart = scope;
    _isSaving = true;
    notifyListeners();
    try {
      if (id != null) {
        await _service.updateSkill(id, title: title, description: description, evidence: evidence);
      } else {
        await _service.submitSkill(title: title, description: description, evidence: evidence!);
      }
      if (!isStale(scopeAtStart)) fetchSkills().catchError((_) {});
    } finally {
      if (!isStale(scopeAtStart)) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  Future<void> deleteSkill(int id) async {
    final scopeAtStart = scope;
    _isLoading = true;
    notifyListeners();
    try {
      await _service.deleteSkill(id);
    } catch (_) {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
      rethrow;
    }
    // Penghapusan sudah berhasil; gagal memuat ulang tidak dianggap gagal hapus.
    if (!isStale(scopeAtStart)) await fetchSkills().catchError((_) {});
  }

  // ---------------------------------------------------------------------------
  // Tandai rekomendasi selesai (disimpan lokal di perangkat)
  // ---------------------------------------------------------------------------

  /// Tandai selesai / batalkan tanda. Mengembalikan `true` jika sekarang
  /// berstatus selesai.
  Future<bool> toggleRecommendationDone(String title) async {
    final prefs = await SharedPreferences.getInstance();
    final hidden = prefs.getStringList(_hiddenKey) ?? [];
    final bool isMarked;
    if (hidden.contains(title)) {
      hidden.remove(title);
      isMarked = false;
    } else {
      hidden.add(title);
      isMarked = true;
    }
    await prefs.setStringList(_hiddenKey, hidden);
    _hiddenTitles = hidden;
    notifyListeners();
    return isMarked;
  }

  /// Tandai selesai (tanpa membatalkan jika sudah selesai).
  Future<void> markRecommendationDone(String title) async {
    if (_hiddenTitles.contains(title)) return;
    await toggleRecommendationDone(title);
  }

  @override
  void reset() {
    _skills = [];
    _allRecommendations = [];
    _hiddenTitles = [];
    _isLoading = false;
    _hasLoaded = false;
    _isSaving = false;
    _currentPage = 1;
  }
}
