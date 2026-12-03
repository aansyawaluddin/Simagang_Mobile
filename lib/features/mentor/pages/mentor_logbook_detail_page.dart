import 'package:flutter/material.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../data/mentor_service.dart';
import '../widgets/mentor_widgets.dart';

/// Detail logbook: isi aktivitas, foto, komentar mentor, dan tombol setujui.
/// Mengembalikan data terbaru lewat `Navigator.pop` bila ada perubahan.
class MentorLogbookDetailPage extends StatefulWidget {
  final int logbookId;
  const MentorLogbookDetailPage({super.key, required this.logbookId});

  @override
  State<MentorLogbookDetailPage> createState() => _MentorLogbookDetailPageState();
}

class _MentorLogbookDetailPageState extends State<MentorLogbookDetailPage> {
  static const _tone = MentorTone.logbook;
  final _service = MentorService();
  final _commentController = TextEditingController();

  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  bool _sending = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.logbookDetail(widget.logbookId);
      if (mounted) setState(() => _data = Map<String, dynamic>.from(res['data'] as Map));
    } catch (e) {
      if (mounted) setState(() => _error = MentorService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: error ? AppColors.error : AppColors.secondary),
    );
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      final res = await _service.commentLogbook(widget.logbookId, text);
      if (!mounted) return;
      _commentController.clear();
      FocusScope.of(context).unfocus();
      setState(() {
        _data = Map<String, dynamic>.from(res['data'] as Map);
        _changed = true;
      });
      _snack('Komentar terkirim');
    } catch (e) {
      if (mounted) _snack(MentorService.errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _approve() async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const MIconChip(icon: Icons.verified_rounded, tone: AppTone.green, size: 48),
        title: const Text('Setujui Logbook', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Logbook ini akan ditandai disetujui.', textAlign: TextAlign.center),
            const SizedBox(height: 14),
            TextField(
              controller: noteController,
              maxLines: 3,
              minLines: 2,
              decoration: const InputDecoration(hintText: 'Catatan untuk peserta (opsional)'),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.outline)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    final note = noteController.text.trim();
    noteController.dispose();
    if (confirmed != true) return;

    setState(() => _sending = true);
    try {
      final res = await _service.approveLogbook(widget.logbookId, note: note);
      if (!mounted) return;
      setState(() {
        _data = Map<String, dynamic>.from(res['data'] as Map);
        _changed = true;
      });
      _snack('Logbook disetujui');
    } catch (e) {
      if (mounted) _snack(MentorService.errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final approved = data?['approval_status'] == 'approved';
    final comments = ((data?['comments'] as List?) ?? const []).whereType<Map>().toList();
    final intern = data?['intern'] as Map<String, dynamic>?;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed ? _data : null);
      },
      child: Scaffold(
        appBar: AppBar(titleSpacing: 0, title: const Text('Detail Logbook')),
        bottomNavigationBar: data == null
            ? null
            : SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.newline,
                          decoration: const InputDecoration(
                            hintText: 'Tulis komentar…',
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _sending ? null : _sendComment,
                        icon: _sending
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              if (data == null)
                MentorListState(
                  isLoading: _loading,
                  hasData: false,
                  error: _error,
                  onRetry: _load,
                  emptyIcon: Icons.menu_book_outlined,
                  emptyTitle: 'Logbook tidak ditemukan',
                  child: const SizedBox(),
                )
              else ...[
                MHero.tone(
                  _tone,
                  child: Row(
                    children: [
                      InternAvatar.of(intern, size: 52, tone: _tone),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              intern?['name']?.toString() ?? '-',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                            ),
                            const SizedBox(height: 2),
                            Text(formatDateLong(data['date']), style: TextStyle(fontSize: 12.5, color: _tone.fg)),
                            const SizedBox(height: 8),
                            ApprovalBadge(data['approval_status']?.toString()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                MCard(
                  icon: Icons.edit_note_rounded,
                  tone: _tone,
                  title: 'Aktivitas',
                  subtitle: 'Dicatat ${formatDateTime(data['created_at'])}',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        data['activity']?.toString() ?? '-',
                        style: const TextStyle(fontSize: 13.5, height: 1.55, color: AppColors.onSurface),
                      ),
                      if (data['photo_path'] != null) ...[
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, c) => PrivatePhoto(
                            kind: MentorPhotoKind.logbook,
                            path: data['photo_path'].toString(),
                            width: c.maxWidth,
                            height: 200,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (approved)
                  MCard(
                    icon: Icons.verified_rounded,
                    tone: AppTone.green,
                    title: 'Sudah Disetujui',
                    subtitle: [
                      if (data['approver_name'] != null) 'oleh ${data['approver_name']}',
                      if (data['approved_at'] != null) formatDateTime(data['approved_at']),
                    ].join(' · '),
                    child: (data['approval_note']?.toString() ?? '').isEmpty
                        ? const SizedBox.shrink()
                        : Text(data['approval_note'].toString(), style: const TextStyle(fontSize: 13, height: 1.5)),
                  )
                else
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _sending ? null : _approve,
                      icon: const Icon(Icons.verified_rounded),
                      label: const Text('Setujui Logbook'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
                    ),
                  ),
                const SizedBox(height: 16),
                MCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  tone: MentorTone.dashboard,
                  title: 'Komentar Mentor',
                  subtitle: comments.isEmpty ? 'Belum ada komentar' : '${comments.length} komentar',
                  child: comments.isEmpty
                      ? const MEmpty(
                          icon: Icons.forum_outlined,
                          title: 'Belum ada komentar',
                          subtitle: 'Tulis masukan untuk peserta di kolom bawah.',
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < comments.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: MentorTone.dashboard.bg,
                                  borderRadius: BorderRadius.circular(AppRadius.xl),
                                  border: Border.all(color: MentorTone.dashboard.line),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            comments[i]['mentor_name']?.toString() ?? 'Mentor',
                                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: MentorTone.dashboard.fg),
                                          ),
                                        ),
                                        Text(
                                          formatDateTime(comments[i]['created_at']),
                                          style: const TextStyle(fontSize: 10.5, color: AppColors.outline),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(comments[i]['comment']?.toString() ?? '', style: const TextStyle(fontSize: 13, height: 1.45)),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
