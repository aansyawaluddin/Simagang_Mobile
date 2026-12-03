import 'package:flutter/foundation.dart';
import '../../../shared/providers/user_scoped_provider.dart';
import '../data/workspace_models.dart';
import '../data/workspace_service.dart';

/// Daftar kelompok Workspace milik user (tab Workspace), untuk intern dan mentor.
class WorkspaceListProvider extends ChangeNotifier with UserScopedProvider {
  final WorkspaceService _service = WorkspaceService();

  List<WsWorkspace> _items = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;
  Future<void>? _inFlight;

  List<WsWorkspace> get items => _items;
  List<WsWorkspace> get active => _items.where((w) => !w.isArchived).toList();
  List<WsWorkspace> get finished => _items.where((w) => w.isArchived).toList();
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;

  /// Jumlah pesan channel belum dibaca di semua kelompok aktif (lencana tab).
  int get unreadMessages => active.fold(0, (sum, w) => sum + w.unreadMessages);

  Future<void> fetch() => _inFlight ??= _fetch().whenComplete(() => _inFlight = null);

  Future<void> _fetch() async {
    final scopeAtStart = scope;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final items = await _service.workspaces();
      if (isStale(scopeAtStart)) return;
      _items = items;
    } catch (e) {
      if (isStale(scopeAtStart)) return;
      _error = WorkspaceService.errorMessage(e);
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        _hasLoaded = true;
        notifyListeners();
      }
    }
  }

  @override
  void reset() {
    _items = [];
    _isLoading = false;
    _hasLoaded = false;
    _error = null;
    _inFlight = null;
  }
}
