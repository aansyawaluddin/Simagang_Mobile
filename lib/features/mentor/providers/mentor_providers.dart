import 'package:flutter/foundation.dart';
import '../../../shared/providers/user_scoped_provider.dart';
import '../data/mentor_service.dart';

/// Ringkasan dashboard mentor.
class MentorDashboardProvider extends ChangeNotifier with UserScopedProvider {
  final MentorService _service = MentorService();

  Map<String, dynamic>? _data;
  bool _isLoading = false;
  String? _error;

  Map<String, dynamic>? get data => _data;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Map<String, dynamic> get stats => Map<String, dynamic>.from(_data?['stats'] as Map? ?? const {});
  List<Map<String, dynamic>> list(String key) => _asList(_data?[key]);

  Future<void> fetch() async {
    final scopeAtStart = scope;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _service.dashboard();
      if (isStale(scopeAtStart)) return;
      _data = Map<String, dynamic>.from(res['data'] as Map? ?? const {});
    } catch (e) {
      if (isStale(scopeAtStart)) return;
      _error = MentorService.errorMessage(e);
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void reset() {
    _data = null;
    _isLoading = false;
    _error = null;
  }
}

/// Daftar berhalaman dengan filter. Respons API: `{data: [...], meta: {...}, ...}`;
/// kunci tambahan (mis. `interns`, `counts`, `absent_today`) disimpan di [extra].
abstract class MentorPagedProvider extends ChangeNotifier with UserScopedProvider {
  final MentorService service = MentorService();

  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic> _extra = {};
  Map<String, dynamic> _filters = {};
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _isLoading = false;
  bool _loaded = false;
  String? _error;

  List<Map<String, dynamic>> get items => _items;
  Map<String, dynamic> get extra => _extra;
  Map<String, dynamic> get filters => Map.unmodifiable(_filters);
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get isLoading => _isLoading;
  bool get loaded => _loaded;
  String? get error => _error;

  /// Pilihan peserta untuk filter (dari kunci `interns` di respons).
  List<Map<String, dynamic>> get internOptions => _asList(_extra['interns']);

  @protected
  Future<Map<String, dynamic>> request(Map<String, dynamic> query);

  Future<void> fetch({int? page}) async {
    final scopeAtStart = scope;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await request({..._filters, 'page': page ?? _currentPage});
      if (isStale(scopeAtStart)) return;
      _items = _asList(res['data']);
      final meta = Map<String, dynamic>.from(res['meta'] as Map? ?? const {});
      _currentPage = _toInt(meta['current_page'], 1);
      _lastPage = _toInt(meta['last_page'], 1);
      _total = _toInt(meta['total'], _items.length);
      _extra = Map<String, dynamic>.from(res)..remove('data')..remove('meta');
      _loaded = true;
    } catch (e) {
      if (isStale(scopeAtStart)) return;
      _error = MentorService.errorMessage(e);
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Ganti filter lalu muat ulang dari halaman 1. Nilai null/kosong menghapus filter.
  Future<void> setFilters(Map<String, dynamic> changes) {
    for (final entry in changes.entries) {
      final v = entry.value;
      if (v == null || v.toString().isEmpty) {
        _filters.remove(entry.key);
      } else {
        _filters[entry.key] = v;
      }
    }
    return fetch(page: 1);
  }

  Future<void> clearFilters({Map<String, dynamic> keep = const {}}) {
    _filters = Map.of(keep);
    return fetch(page: 1);
  }

  /// Perbarui satu item di daftar (mis. setelah logbook disetujui) tanpa memuat ulang.
  void replaceItem(int id, Map<String, dynamic> updated) {
    final i = _items.indexWhere((e) => e['id'] == id);
    if (i < 0) return;
    _items[i] = {..._items[i], ...updated};
    notifyListeners();
  }

  @override
  void reset() {
    _items = [];
    _extra = {};
    _filters = {};
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _isLoading = false;
    _loaded = false;
    _error = null;
  }
}

class MentorInternProvider extends MentorPagedProvider {
  @override
  Future<Map<String, dynamic>> request(Map<String, dynamic> query) => service.interns(query);

  int count(String key) => _toInt((extra['counts'] as Map?)?[key], 0);
}

class MentorAttendanceProvider extends MentorPagedProvider {
  @override
  Future<Map<String, dynamic>> request(Map<String, dynamic> query) => service.attendances(query);

  List<Map<String, dynamic>> get absentToday => _asList(extra['absent_today']);
}

class MentorLogbookProvider extends MentorPagedProvider {
  @override
  Future<Map<String, dynamic>> request(Map<String, dynamic> query) => service.logbooks(query);
}

class MentorMicroSkillProvider extends MentorPagedProvider {
  @override
  Future<Map<String, dynamic>> request(Map<String, dynamic> query) => service.microSkills(query);

  int get totalSubmissions => _toInt(extra['total_submissions'], 0);
}

class MentorLeaderboardProvider extends MentorPagedProvider {
  @override
  Future<Map<String, dynamic>> request(Map<String, dynamic> query) => service.leaderboard(query);
}

class MentorReportProvider extends MentorPagedProvider {
  @override
  Future<Map<String, dynamic>> request(Map<String, dynamic> query) => service.reports(query);
}

List<Map<String, dynamic>> _asList(dynamic value) {
  if (value is! List) return [];
  return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

int _toInt(dynamic value, int fallback) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
