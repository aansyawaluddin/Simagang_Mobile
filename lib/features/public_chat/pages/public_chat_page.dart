import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/public_chat_message.dart';
import '../providers/public_chat_provider.dart';

/// Ruang obrolan untuk semua pengguna yang login (intern, mentor, admin, dst.).
/// Mentor bisa mengirim/menyematkan pengumuman selama 7 atau 30 hari.
class PublicChatPage extends StatefulWidget {
  const PublicChatPage({super.key});

  @override
  State<PublicChatPage> createState() => _PublicChatPageState();
}

class _PublicChatPageState extends State<PublicChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final PublicChatProvider _chat;
  bool _opened = false;

  /// Lama sematan bila pesan berikutnya dikirim sebagai pengumuman (mentor).
  int? _pinDays;
  bool _pinsExpanded = false;

  @override
  void initState() {
    super.initState();
    _chat = context.read<PublicChatProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _opened = true;
      _chat.openChat();
    });
  }

  @override
  void dispose() {
    if (_opened) _chat.closeChat();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int? get _myId => int.tryParse('${context.read<AuthProvider>().user?['id'] ?? ''}');

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _chat.isSending) return;
    try {
      await _chat.send(text, pinDays: _pinDays);
      if (!mounted) return;
      _input.clear();
      setState(() => _pinDays = null);
      if (_scroll.hasClients) {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    } catch (e) {
      if (mounted) _toast(e.toString());
    }
  }

  Future<int?> _askPinDays(String title) {
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            for (final days in const [7, 30])
              ListTile(
                leading: const Icon(Icons.push_pin_outlined),
                title: Text('Sematkan $days hari'),
                onTap: () => Navigator.pop(context, days),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleAnnouncement() async {
    if (_pinDays != null) {
      setState(() => _pinDays = null);
      return;
    }
    final days = await _askPinDays('Kirim sebagai pengumuman');
    if (days != null && mounted) setState(() => _pinDays = days);
  }

  Future<void> _showActions(PublicChatMessage message, {required bool mine, required bool isMentor}) async {
    final pinned = _chat.isPinned(message.id);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Salin pesan'),
              onTap: () => Navigator.pop(context, 'copy'),
            ),
            if (mine && isMentor && !pinned)
              ListTile(
                leading: const Icon(Icons.push_pin_outlined),
                title: const Text('Sematkan sebagai pengumuman'),
                onTap: () => Navigator.pop(context, 'pin'),
              ),
            if (mine && pinned)
              ListTile(
                leading: const Icon(Icons.push_pin_rounded, color: AppColors.error),
                title: const Text('Hapus dari pengumuman'),
                onTap: () => Navigator.pop(context, 'unpin'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    try {
      switch (action) {
        case 'copy':
          await Clipboard.setData(ClipboardData(text: message.text));
          if (mounted) _toast('Pesan disalin.');
        case 'pin':
          final days = await _askPinDays('Sematkan pesan');
          if (days == null) return;
          await _chat.pin(message, days);
          if (mounted) _toast('Pesan disematkan $days hari.');
        case 'unpin':
          await _chat.unpin(message);
          if (mounted) _toast('Pengumuman dihapus.');
      }
    } catch (e) {
      if (mounted) _toast(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<PublicChatProvider>();
    final isMentor = context.watch<AuthProvider>().isMentor;
    final myId = _myId;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Chat Publik', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (chat.hasLoaded) ...[
                  Tooltip(
                    message: chat.isLive ? 'Tersambung langsung' : 'Memperbarui berkala',
                    child: Icon(Icons.circle, size: 8, color: chat.isLive ? AppColors.secondary : AppColors.outlineVariant),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  chat.hasLoaded ? '${chat.online} orang online' : 'Memuat…',
                  style: const TextStyle(fontSize: 12, color: AppColors.outline, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (chat.pins.isNotEmpty) _pinsBanner(chat.pins, myId),
          Expanded(child: _messageList(chat, myId, isMentor)),
          _composer(chat, isMentor),
        ],
      ),
    );
  }

  Widget _messageList(PublicChatProvider chat, int? myId, bool isMentor) {
    if (chat.isLoading && chat.messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (chat.error != null && chat.messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          MEmpty(
            icon: Icons.cloud_off_rounded,
            title: 'Chat belum bisa dimuat',
            subtitle: chat.error,
            action: FilledButton(onPressed: () => chat.reload().catchError((_) {}), child: const Text('Coba lagi')),
          ),
        ],
      );
    }
    if (chat.messages.isEmpty) {
      return const Center(
        child: MEmpty(
          icon: Icons.forum_outlined,
          title: 'Belum ada pesan',
          subtitle: 'Mulai obrolan dengan menyapa semua peserta dan mentor.',
        ),
      );
    }

    // Daftar dibalik supaya pesan terbaru menempel di bawah dan ikut tergulir saat masuk.
    final items = chat.messages.reversed.toList();
    return RefreshIndicator(
      onRefresh: () => chat.reload().catchError((_) {}),
      child: ListView.builder(
        controller: _scroll,
        reverse: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final message = items[i];
          final older = i + 1 < items.length ? items[i + 1] : null;
          final newer = i > 0 ? items[i - 1] : null;
          final newDay = older == null || !_sameDay(older.sentAt, message.sentAt);
          // Nama ditampilkan di pesan pertama dari rangkaian pesan beruntun orang yang sama.
          final startsGroup = newDay || older.userId != message.userId;
          final endsGroup = newer == null || newer.userId != message.userId || !_sameDay(newer.sentAt, message.sentAt);
          final mine = message.userId == myId;
          return Column(
            children: [
              if (newDay) _dayDivider(message.sentAt),
              _Bubble(
                message: message,
                mine: mine,
                showName: startsGroup && !mine,
                pinned: chat.isPinned(message.id),
                spacing: endsGroup ? 10 : 3,
                onLongPress: () => _showActions(message, mine: mine, isMentor: isMentor),
              ),
            ],
          );
        },
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _dayDivider(DateTime date) {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    final label = _sameDay(date, now)
        ? 'Hari ini'
        : _sameDay(date, yesterday)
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

  Widget _pinsBanner(List<PublicChatMessage> pins, int? myId) {
    final shown = _pinsExpanded ? pins : pins.take(1).toList();
    final tone = AppTone.amber;
    return Material(
      color: tone.bg,
      child: InkWell(
        onTap: pins.length > 1 ? () => setState(() => _pinsExpanded = !_pinsExpanded) : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: tone.line))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.campaign_rounded, size: 16, color: tone.icon),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      pins.length > 1 ? 'Pengumuman (${pins.length})' : 'Pengumuman',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: tone.fg),
                    ),
                  ),
                  if (pins.length > 1)
                    Icon(_pinsExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 20, color: tone.fg),
                ],
              ),
              for (final pin in shown)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pin.text,
                              maxLines: _pinsExpanded ? 6 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: AppColors.onSurface, height: 1.35),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${pin.name} · sampai ${DateFormat('d MMM y', 'id').format(pin.pinnedUntil ?? pin.sentAt)}',
                              style: const TextStyle(fontSize: 11, color: AppColors.outline),
                            ),
                          ],
                        ),
                      ),
                      if (pin.userId == myId)
                        IconButton(
                          tooltip: 'Hapus dari pengumuman',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () async {
                            try {
                              await _chat.unpin(pin);
                            } catch (e) {
                              if (mounted) _toast(e.toString());
                            }
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _composer(PublicChatProvider chat, bool isMentor) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_pinDays != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                  child: Row(
                    children: [
                      MBadge.tone('Pengumuman · disematkan $_pinDays hari', AppTone.amber, icon: Icons.campaign_rounded),
                      const Spacer(),
                      TextButton(onPressed: () => setState(() => _pinDays = null), child: const Text('Batal')),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (isMentor)
                    IconButton(
                      tooltip: 'Kirim sebagai pengumuman',
                      onPressed: chat.isSending ? null : _toggleAnnouncement,
                      icon: Icon(
                        _pinDays != null ? Icons.campaign_rounded : Icons.campaign_outlined,
                        color: _pinDays != null ? AppTone.amber.icon : AppColors.outline,
                      ),
                    ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        hintText: _pinDays != null ? 'Tulis pengumuman…' : 'Tulis pesan…',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(22)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'Kirim',
                    onPressed: chat.isSending ? null : _send,
                    icon: chat.isSending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, size: 20),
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

class _Bubble extends StatelessWidget {
  final PublicChatMessage message;
  final bool mine;
  final bool showName;
  final bool pinned;
  final double spacing;
  final VoidCallback onLongPress;

  const _Bubble({
    required this.message,
    required this.mine,
    required this.showName,
    required this.pinned,
    required this.spacing,
    required this.onLongPress,
  });

  static AppTone _roleTone(String role) => switch (role) {
        'admin' => AppTone.rose,
        'mentor' => AppTone.violet,
        'institusi' || 'industri' => AppTone.teal,
        _ => AppTone.blue,
      };

  @override
  Widget build(BuildContext context) {
    final tone = _roleTone(message.role);
    final bg = mine ? AppColors.primary : AppColors.surfaceContainerLowest;
    final fg = mine ? Colors.white : AppColors.onSurface;
    final time = DateFormat('HH:mm').format(message.sentAt);

    return Padding(
      padding: EdgeInsets.only(bottom: spacing),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          child: GestureDetector(
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(mine ? 16 : 4),
                  bottomRight: Radius.circular(mine ? 4 : 16),
                ),
                border: mine ? null : Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showName)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              message.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: tone.fg),
                            ),
                          ),
                          if (message.role != 'intern') ...[
                            const SizedBox(width: 6),
                            MBadge.tone(message.roleLabel, tone),
                          ],
                        ],
                      ),
                    ),
                  Text(message.text, style: TextStyle(fontSize: 14, color: fg, height: 1.35)),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (pinned) ...[
                        Icon(Icons.push_pin_rounded, size: 11, color: mine ? Colors.white70 : AppColors.outline),
                        const SizedBox(width: 3),
                      ],
                      Text(time, style: TextStyle(fontSize: 10.5, color: mine ? Colors.white70 : AppColors.outline)),
                    ],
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
