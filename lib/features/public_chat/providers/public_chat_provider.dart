import 'dart:async';
import 'package:flutter/widgets.dart';
import '../../../shared/providers/user_scoped_provider.dart';
import '../data/public_chat_message.dart';
import '../../../core/reverb_client.dart';
import '../data/public_chat_service.dart';

/// State Chat Publik untuk intern dan mentor.
///
/// Pesan masuk realtime lewat Laravel Reverb (channel privat `public-chat`)
/// selama halaman chat atau tombol lencananya tampil. Polling tetap berjalan
/// sebagai cadangan, sama seperti web: saat websocket tersambung hanya tiap
/// 30 dtk (halaman chat) / 60 dtk (lencana) untuk jumlah online; saat terputus
/// tiap 5 dtk / 30 dtk. Semua berhenti saat aplikasi di latar belakang.
class PublicChatProvider extends ChangeNotifier with UserScopedProvider, WidgetsBindingObserver {
  PublicChatProvider() {
    WidgetsBinding.instance.addObserver(this);
  }

  static const openInterval = Duration(seconds: 5);
  static const badgeInterval = Duration(seconds: 30);
  static const liveOpenInterval = Duration(seconds: 30);
  static const liveBadgeInterval = Duration(seconds: 60);

  final PublicChatService _service = PublicChatService();
  ReverbListener? _realtime;

  List<PublicChatMessage> _messages = [];
  List<PublicChatMessage> _pins = [];
  int _online = 0;
  int _unread = 0;
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isSending = false;
  String? _error;

  int _viewers = 0;
  int _badgeWatchers = 0;
  bool _inForeground = true;
  Timer? _timer;
  Future<void>? _inFlight;
  bool _refreshAgain = false;
  bool _disposed = false;

  /// Urut dari yang paling lama ke yang terbaru.
  List<PublicChatMessage> get messages => _messages;
  List<PublicChatMessage> get pins => _pins;
  int get online => _online;
  int get unread => _unread;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isSending => _isSending;
  String? get error => _error;

  /// Tersambung realtime (websocket) atau hanya polling.
  bool get isLive => _realtime?.isLive ?? false;

  bool get _viewing => _viewers > 0;

  // ---------------------------------------------------------------------------
  // Siklus hidup halaman & lencana
  // ---------------------------------------------------------------------------

  /// Dipanggil halaman chat saat dibuka.
  void openChat() {
    _viewers++;
    _unread = 0;
    notifyListeners();
    refresh().catchError((_) {});
    _schedule();
  }

  void closeChat() {
    // Satu permintaan terakhir dengan viewing=1 supaya pesan yang masuk lewat
    // websocket ikut tercatat sudah dibaca di server.
    if (_viewers == 1 && _hasLoaded) refresh().catchError((_) {});
    if (_viewers > 0) _viewers--;
    _schedule();
  }

  /// Dipanggil tombol chat (lencana) saat tampil di layar.
  void watchBadge() {
    _badgeWatchers++;
    if (_badgeWatchers == 1 && !_viewing) refresh().catchError((_) {});
    _schedule();
  }

  void unwatchBadge() {
    if (_badgeWatchers > 0) _badgeWatchers--;
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _inForeground) return;
    _inForeground = foreground;
    if (foreground && (_viewing || _badgeWatchers > 0)) refresh().catchError((_) {});
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    final active = _inForeground && (_viewing || _badgeWatchers > 0);
    if (!active) {
      _realtime?.cancel();
      _realtime = null;
      return;
    }
    _realtime ??= ReverbClient.instance.listen('public-chat', onEvent: _onRealtimeEvent, onLive: _onLiveChanged);
    final live = isLive;
    final interval = _viewing ? (live ? liveOpenInterval : openInterval) : (live ? liveBadgeInterval : badgeInterval);
    _timer = Timer.periodic(interval, (_) => refresh().catchError((_) {}));
  }

  // ---------------------------------------------------------------------------
  // Realtime
  // ---------------------------------------------------------------------------

  void _onLiveChanged(bool live) {
    // Bisa terpanggil di tengah build (reset akun) atau saat dispose, jadi ditunda.
    Future.microtask(() {
      if (_disposed) return;
      // Tersambung atau terputus: kejar pesan yang mungkin terlewat, lalu atur ulang jeda polling.
      if (_viewing || _badgeWatchers > 0) refresh().catchError((_) {});
      _schedule();
      notifyListeners();
    });
  }

  void _onRealtimeEvent(String event, Map<String, dynamic> data) {
    switch (event) {
      case 'message.created':
        final raw = data['message'];
        // Saat halaman chat terbuka pesan langsung ditambahkan; di luar itu
        // muat dari server supaya hitungan belum-dibaca (tanpa pesan sendiri) tetap benar.
        if (raw is Map && _viewing && _hasLoaded) {
          _messages = _merge(_messages, [PublicChatMessage.fromJson(Map<String, dynamic>.from(raw))]);
          notifyListeners();
        } else {
          refresh().catchError((_) {});
        }
      case 'pins.changed':
        refresh().catchError((_) {});
      case 'message.hidden':
        final id = int.tryParse('${data['id']}');
        if (id == null) return;
        _messages = _messages.where((m) => m.id != id).toList();
        _pins = _pins.where((m) => m.id != id).toList();
        notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------------

  /// Muat 50 pesan terakhir bila belum ada, selain itu ambil pesan setelah
  /// pesan terakhir. Permintaan yang bertumpuk digabung jadi satu.
  Future<void> refresh() {
    if (_inFlight != null) {
      // Sinyal yang datang saat sedang memuat digabung jadi satu muat ulang berikutnya.
      _refreshAgain = true;
      return _inFlight!;
    }
    return _inFlight = _fetch().whenComplete(() {
      _inFlight = null;
      if (_refreshAgain) {
        _refreshAgain = false;
        refresh().catchError((_) {});
      }
    });
  }

  /// Muat ulang semuanya dari awal (tarik untuk menyegarkan).
  Future<void> reload() async {
    try {
      await _inFlight;
    } catch (_) {}
    _messages = [];
    _hasLoaded = false;
    return refresh();
  }

  Future<void> _fetch() async {
    final scopeAtStart = scope;
    final initial = !_hasLoaded || _messages.isEmpty;
    if (initial && _viewing) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final snap = await _service.fetch(after: initial ? null : _messages.last.id, viewing: _viewing);
      if (isStale(scopeAtStart)) return;
      _messages = initial ? snap.messages : _merge(_messages, snap.messages);
      _pins = snap.pins;
      _online = snap.online;
      _unread = _viewing ? 0 : snap.unread;
      _error = null;
      _hasLoaded = true;
    } catch (e) {
      if (isStale(scopeAtStart)) return;
      // Gagal polling di belakang layar tidak perlu ditampilkan bila pesan sudah ada.
      if (_messages.isEmpty) _error = PublicChatService.errorMessage(e);
      rethrow;
    } finally {
      if (!isStale(scopeAtStart)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  static List<PublicChatMessage> _merge(List<PublicChatMessage> current, List<PublicChatMessage> incoming) {
    if (incoming.isEmpty) return current;
    final seen = {for (final m in current) m.id};
    return [...current, ...incoming.where((m) => seen.add(m.id))]..sort((a, b) => a.id.compareTo(b.id));
  }

  /// Kirim pesan. Melempar pesan error (String) yang siap ditampilkan.
  Future<void> send(String text, {int? pinDays}) async {
    final scopeAtStart = scope;
    _isSending = true;
    notifyListeners();
    try {
      final message = await _service.send(text, pinDays: pinDays);
      if (isStale(scopeAtStart)) return;
      _messages = _merge(_messages, [message]);
      if (message.isPinned) _pins = [message, ..._pins.where((p) => p.id != message.id)];
    } catch (e) {
      throw PublicChatService.errorMessage(e);
    } finally {
      if (!isStale(scopeAtStart)) {
        _isSending = false;
        notifyListeners();
      }
    }
  }

  /// Sematkan pesan sendiri sebagai pengumuman (khusus mentor).
  Future<void> pin(PublicChatMessage message, int days) => _updatePins(() => _service.pin(message.id, days));

  Future<void> unpin(PublicChatMessage message) => _updatePins(() => _service.unpin(message.id));

  Future<void> _updatePins(Future<List<PublicChatMessage>> Function() request) async {
    final scopeAtStart = scope;
    try {
      final pins = await request();
      if (isStale(scopeAtStart)) return;
      _pins = pins;
      notifyListeners();
    } catch (e) {
      throw PublicChatService.errorMessage(e);
    }
  }

  bool isPinned(int messageId) => _pins.any((p) => p.id == messageId);

  @override
  void reset() {
    _messages = [];
    _pins = [];
    _online = 0;
    _unread = 0;
    _isLoading = false;
    _hasLoaded = false;
    _isSending = false;
    _error = null;
    _inFlight = null;
    _refreshAgain = false;
    // Token berganti: sambung ulang dengan token akun baru.
    _realtime?.cancel();
    _realtime = null;
    ReverbClient.instance.resetSession();
    Future.microtask(() {
      if (!_disposed) _schedule();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _realtime?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
