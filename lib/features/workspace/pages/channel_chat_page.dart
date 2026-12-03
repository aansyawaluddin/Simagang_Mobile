import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/reverb_client.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/workspace_models.dart';
import '../data/workspace_service.dart';
import '../widgets/ws_widgets.dart';

/// Percakapan satu channel Workspace (#umum tim, topik, DM intern–mentor, #pengumuman).
///
/// Pesan baru datang lewat sinyal realtime `message.changed` (Reverb); polling
/// `after`/`since` tetap berjalan sebagai cadangan: tiap 5 dtk tanpa realtime,
/// 30 dtk saat tersambung. Thread, reaksi, dan lampiran tampil ringkas (kelola di web).
class ChannelChatPage extends StatefulWidget {
  final WsChannel channel;
  const ChannelChatPage({super.key, required this.channel});

  @override
  State<ChannelChatPage> createState() => _ChannelChatPageState();
}

class _ChannelChatPageState extends State<ChannelChatPage> with WidgetsBindingObserver {
  final _service = WorkspaceService();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  /// Urut lama → baru.
  List<WsMessage> _messages = [];
  bool _loading = true;
  bool _loadingOlder = false;
  bool _hasMoreBefore = false;
  bool _sending = false;
  String? _error;
  String? _serverTime;
  int _lastReadSent = 0;

  /// Pesan yang sedang diedit (komposer berganti mode edit).
  WsMessage? _editing;

  Timer? _timer;
  ReverbListener? _realtime;
  bool _live = false;
  bool _polling = false;
  bool _pollAgain = false;

  WsChannel get _channel => widget.channel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    _loadInitial();
    _realtime = ReverbClient.instance.listen(
      _channel.realtimeChannel,
      onEvent: (event, data) {
        if (event == 'message.changed' && '${data['channel_id']}' == '${_channel.id}') _poll();
      },
      onLive: (live) => Future.microtask(() {
        if (!mounted) return;
        setState(() => _live = live);
        _poll(); // kejar pesan yang terlewat saat tersambung/terputus
        _schedule();
      }),
    );
    _schedule();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _realtime?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _poll();
      _schedule();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: _live ? 30 : 5), (_) => _poll());
  }

  void _onScroll() {
    // Daftar dibalik: "atas" = ujung maksimum gulir.
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) _loadOlder();
  }

  Future<void> _loadInitial() async {
    try {
      final page = await _service.messages(_channel.id);
      if (!mounted) return;
      setState(() {
        _messages = page.messages;
        _hasMoreBefore = page.hasMoreBefore;
        _serverTime = page.serverTime;
        _error = null;
      });
      _markRead();
    } catch (e) {
      if (mounted) setState(() => _error = WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadOlder() async {
    if (_loadingOlder || !_hasMoreBefore || _messages.isEmpty) return;
    setState(() => _loadingOlder = true);
    try {
      final page = await _service.messages(_channel.id, before: _messages.first.id);
      if (!mounted) return;
      setState(() {
        _messages = _merge(page.messages, _messages);
        _hasMoreBefore = page.hasMoreBefore;
      });
    } catch (_) {
      // Dicoba lagi saat digulir berikutnya.
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  /// Ambil pesan baru dan pesan lama yang berubah. Permintaan bertumpuk digabung.
  Future<void> _poll() async {
    if (_loading || _error != null) return;
    if (_polling) {
      _pollAgain = true;
      return;
    }
    _polling = true;
    try {
      final after = _messages.isEmpty ? 0 : _messages.map((m) => m.id).reduce((a, b) => a > b ? a : b);
      final page = await _service.messages(_channel.id, after: after, since: _serverTime);
      if (!mounted) return;
      // Polling ikut mengembalikan balasan thread; daftar utama hanya pesan tanpa induk.
      final fresh = page.messages.where((m) => m.parentId == null).toList();
      setState(() {
        _messages = _merge(_messages, [...fresh, ...page.updated.where((m) => m.parentId == null)]);
        _serverTime = page.serverTime ?? _serverTime;
      });
      if (fresh.isNotEmpty) _markRead();
    } catch (_) {
      // Polling di belakang layar: abaikan, dicoba lagi pada jadwal berikutnya.
    } finally {
      _polling = false;
      if (_pollAgain && mounted) {
        _pollAgain = false;
        _poll();
      }
    }
  }

  /// Gabung berdasarkan id; versi yang lebih baru (edit/hapus) menimpa yang lama.
  static List<WsMessage> _merge(List<WsMessage> a, List<WsMessage> b) {
    final byId = {for (final m in a) m.id: m};
    for (final m in b) {
      byId[m.id] = m;
    }
    return byId.values.toList()..sort((x, y) => x.id.compareTo(y.id));
  }

  void _markRead() {
    if (_messages.isEmpty) return;
    final latest = _messages.last.id;
    if (latest <= _lastReadSent) return;
    _lastReadSent = latest;
    _service.markRead(_channel.id, latest).catchError((_) {});
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final editing = _editing;
      final message = editing != null ? await _service.editMessage(editing.id, text) : await _service.sendMessage(_channel.id, text);
      if (!mounted) return;
      _input.clear();
      setState(() {
        _editing = null;
        _messages = _merge(_messages, [message]);
      });
      if (editing == null) {
        _markRead();
        if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    } catch (e) {
      if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _actions(WsMessage m) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.copy_rounded), title: const Text('Salin pesan'), onTap: () => Navigator.pop(context, 'copy')),
            if (m.canEdit)
              ListTile(leading: const Icon(Icons.edit_rounded), title: const Text('Edit pesan'), onTap: () => Navigator.pop(context, 'edit')),
            if (m.canDelete)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text('Hapus pesan', style: TextStyle(color: AppColors.error)),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'copy':
        await Clipboard.setData(ClipboardData(text: m.body));
        if (mounted) wsToast(context, 'Pesan disalin.');
      case 'edit':
        setState(() => _editing = m);
        _input
          ..text = m.body
          ..selection = TextSelection.collapsed(offset: m.body.length);
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Hapus pesan?'),
            content: const Text('Pesan akan tampil sebagai "Pesan ini telah dihapus" untuk semua anggota.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        );
        if (ok != true) return;
        try {
          final deleted = await _service.deleteMessage(m.id);
          if (mounted) setState(() => _messages = _merge(_messages, [deleted]));
        } catch (e) {
          if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = int.tryParse('${context.watch<AuthProvider>().user?['id'] ?? ''}');
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_channel.titleFor(myId), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
            Row(
              children: [
                Icon(Icons.circle, size: 8, color: _live ? AppColors.secondary : AppColors.outlineVariant),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    _channel.description?.isNotEmpty == true ? _channel.description! : (_live ? 'Tersambung langsung' : 'Memperbarui berkala'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.outline, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _list(myId)),
          _composer(),
        ],
      ),
    );
  }

  Widget _list(int? myId) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          MEmpty(
            icon: Icons.cloud_off_rounded,
            title: 'Pesan belum bisa dimuat',
            subtitle: _error,
            action: FilledButton(
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _loadInitial();
              },
              child: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }
    if (_messages.isEmpty) {
      return const Center(child: MEmpty(icon: Icons.forum_outlined, title: 'Belum ada pesan', subtitle: 'Mulai percakapan di channel ini.'));
    }

    final items = _messages.reversed.toList();
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      itemCount: items.length + (_hasMoreBefore ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == items.length) {
          return const Padding(padding: EdgeInsets.all(12), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))));
        }
        final m = items[i];
        final older = i + 1 < items.length ? items[i + 1] : null;
        final newDay = older == null || !_sameDay(older.createdAt, m.createdAt);
        final startsGroup = newDay || older.user?.id != m.user?.id || m.createdAt.difference(older.createdAt).inMinutes > 5;
        final mine = m.user != null && m.user!.id == myId;
        return Column(
          children: [
            if (newDay) _dayDivider(m.createdAt),
            _MessageBubble(message: m, mine: mine, showName: startsGroup && !mine, onLongPress: m.isDeleted ? null : () => _actions(m)),
          ],
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _dayDivider(DateTime date) {
    final now = DateTime.now();
    final label = _sameDay(date, now)
        ? 'Hari ini'
        : _sameDay(date, now.subtract(const Duration(days: 1)))
            ? 'Kemarin'
            : DateFormat('EEEE, d MMMM y', 'id').format(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: AppColors.surfaceContainer, borderRadius: BorderRadius.circular(20)),
          child: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.outline)),
        ),
      ),
    );
  }

  Widget _composer() {
    if (!_channel.canPost) {
      final reason = _channel.type == 'announcement'
          ? 'Hanya mentor dan admin yang dapat memposting di #pengumuman.'
          : 'Channel ini hanya bisa dibaca.';
      return Container(
        width: double.infinity,
        color: AppColors.surfaceContainerLow,
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        child: Text(reason, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.outline)),
      );
    }
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_editing != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 0, 4),
                  child: Row(
                    children: [
                      const Icon(Icons.edit_rounded, size: 15, color: AppColors.primary),
                      const SizedBox(width: 6),
                      const Expanded(child: Text('Mengedit pesan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary))),
                      TextButton(
                        onPressed: () {
                          setState(() => _editing = null);
                          _input.clear();
                        },
                        child: const Text('Batal'),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 5000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan ke ${_channel.titleFor(null)}…',
                        isDense: true,
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(22)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: _editing != null ? 'Simpan' : 'Kirim',
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Icon(_editing != null ? Icons.check_rounded : Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final WsMessage message;
  final bool mine;
  final bool showName;
  final VoidCallback? onLongPress;
  const _MessageBubble({required this.message, required this.mine, required this.showName, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final m = message;
    final system = m.user == null;
    final bg = mine ? AppColors.primary : (system ? AppTone.amber.bg : AppColors.surfaceContainerLowest);
    final fg = mine ? Colors.white : AppColors.onSurface;
    final sub = mine ? Colors.white70 : AppColors.outline;
    final tone = m.user?.role == 'mentor' ? AppTone.violet : (m.user?.role == 'admin' ? AppTone.rose : AppTone.blue);

    final extras = [
      if (m.replyCount > 0) '${m.replyCount} balasan',
      if (m.attachmentsCount > 0) '${m.attachmentsCount} lampiran',
    ];

    return Padding(
      padding: EdgeInsets.only(top: showName ? 8 : 2, bottom: 2),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
          child: GestureDetector(
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
                border: mine ? null : Border.all(color: system ? AppTone.amber.line : AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showName || system)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              m.user?.name ?? 'Simagang',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: system ? AppTone.amber.fg : tone.fg),
                            ),
                          ),
                          if (m.user != null && m.user!.role != 'intern') ...[
                            const SizedBox(width: 6),
                            MBadge.tone(m.user!.roleLabel, tone),
                          ],
                        ],
                      ),
                    ),
                  if (m.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.push_pin_rounded, size: 11, color: sub),
                        const SizedBox(width: 3),
                        Text('Disematkan', style: TextStyle(fontSize: 10.5, color: sub)),
                      ]),
                    ),
                  Text(
                    m.isDeleted ? 'Pesan ini telah dihapus' : m.body,
                    style: TextStyle(fontSize: 14, height: 1.35, color: m.isDeleted ? sub : fg, fontStyle: m.isDeleted ? FontStyle.italic : null),
                  ),
                  if (extras.isNotEmpty && !m.isDeleted)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(extras.join(' · '), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: mine ? Colors.white : AppColors.primary)),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    '${DateFormat('HH:mm').format(m.createdAt)}${m.edited && !m.isDeleted ? ' · diedit' : ''}',
                    style: TextStyle(fontSize: 10.5, color: sub),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
