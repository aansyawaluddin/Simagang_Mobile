import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/workspace_models.dart';
import '../data/workspace_service.dart';
import '../widgets/ws_widgets.dart';
import 'task_form_page.dart';

/// Detail tugas: status, deskripsi, checklist, hasil, lampiran, komentar, riwayat.
/// Saat ditutup mengembalikan `true` bila ada perubahan (daftar tugas dimuat ulang).
class TaskDetailPage extends StatefulWidget {
  final int taskId;

  /// Data kelompok untuk form ubah & penanggung jawab; dimuat sendiri bila tidak diberikan.
  final WsWorkspaceDetail? workspace;
  const TaskDetailPage({super.key, required this.taskId, this.workspace});

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  final _service = WorkspaceService();
  final _comment = TextEditingController();

  WsTaskDetail? _task;
  late WsWorkspaceDetail? _workspace = widget.workspace;
  bool _loading = true;
  bool _busy = false;
  bool _sendingComment = false;
  bool _changed = false;
  String? _error;

  /// Sama dengan `WS.tasks.LOCK_NOTE` di web.
  static const _lockNote =
      'Deadline sudah lewat, hasil tugas tidak dapat dikirim lagi. Hubungi mentor untuk perpanjangan deadline.';

  int? get _myId => int.tryParse('${context.read<AuthProvider>().user?['id'] ?? ''}');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final task = await _service.task(widget.taskId, viewerUserId: _myId);
      if (mounted) setState(() => _task = task);
    } catch (e) {
      if (mounted) setState(() => _error = WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      _changed = true;
      await _load();
      if (mounted && success != null) wsToast(context, success);
    } catch (e) {
      if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<WsWorkspaceDetail?> _ensureWorkspace(WsTask card) async {
    if (_workspace != null) return _workspace;
    try {
      final w = await _service.workspace(card.workspaceId);
      _workspace = w;
      return w;
    } catch (e) {
      if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
      return null;
    }
  }

  Future<void> _edit(WsTaskDetail task) async {
    final w = await _ensureWorkspace(task.card);
    if (w == null || !mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskFormPage(workspaceId: task.card.workspaceId, workspace: w, task: task)),
    );
    if (saved == true && mounted) {
      _changed = true;
      wsToast(context, 'Tugas diperbarui.');
      _load();
    }
  }

  Future<void> _menu(String action, WsTaskDetail task) async {
    switch (action) {
      case 'assignees':
        await _editAssignees(task.card);
      case 'deadline':
        await _extendDeadline(task.card);
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Hapus tugas?'),
            content: Text('"${task.card.title}" beserta checklist, komentar, dan lampirannya akan dihapus.'),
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
        if (ok != true || !mounted) return;
        setState(() => _busy = true);
        try {
          await _service.deleteTask(task.card.id);
          if (!mounted) return;
          wsToast(context, 'Tugas dihapus.');
          Navigator.pop(context, true);
        } catch (e) {
          if (mounted) {
            wsToast(context, WorkspaceService.errorMessage(e));
            setState(() => _busy = false);
          }
        }
    }
  }

  Future<void> _editAssignees(WsTask card) async {
    final w = await _ensureWorkspace(card);
    if (w == null || !mounted) return;
    final selected = {...card.assigneeInternIds};
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text('Penanggung jawab', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                Flexible(
                  child: w.assignableInterns.isEmpty
                      ? const Padding(padding: EdgeInsets.all(20), child: Text('Belum ada anggota yang bisa di-assign.'))
                      : ListView(
                          shrinkWrap: true,
                          children: [
                            for (final i in w.assignableInterns)
                              CheckboxListTile(
                                value: selected.contains(i.id),
                                onChanged: (v) => setSheet(() => v == true ? selected.add(i.id) : selected.remove(i.id)),
                                secondary: WsAvatar(i.asUser, size: 34),
                                title: Text(i.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              ),
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok != true) return;
    await _run(() => _service.setAssignees(card.id, selected.toList()), success: 'Penanggung jawab diperbarui.');
  }

  Future<void> _extendDeadline(WsTask card) async {
    final now = DateTime.now();
    final base = card.dueAt != null && card.dueAt!.isAfter(now) ? card.dueAt! : now;
    final initial = base.add(const Duration(days: 3));
    final date = await showDatePicker(
      context: context,
      helpText: 'Deadline baru',
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(card.dueAt ?? DateTime(0, 1, 1, 17)));
    if (!mounted) return;
    final t = time ?? const TimeOfDay(hour: 17, minute: 0);
    final due = DateTime(date.year, date.month, date.day, t.hour, t.minute);

    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Perpanjang deadline'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Deadline baru: ${WsDueText.format(due)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Alasan (opsional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Perpanjang')),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => _service.extendDeadline(card.id, due, reason: reason.text), success: 'Deadline diperpanjang.');
  }

  /// Mentor menilai tugas: setujui (nilai opsional) atau minta revisi (catatan wajib).
  Future<void> _review(WsTask card, {required bool approve}) async {
    final feedback = TextEditingController();
    final score = TextEditingController();
    final form = GlobalKey<FormState>();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(approve ? 'Setujui tugas' : 'Minta revisi', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                approve ? 'Tugas pindah ke Selesai dan intern diberi tahu.' : 'Tugas kembali ke intern untuk diperbaiki.',
                style: const TextStyle(fontSize: 12.5, color: AppColors.outline),
              ),
              const SizedBox(height: 16),
              if (approve) ...[
                const MFieldLabel('Nilai', optional: true, hint: '0–100'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: score,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Mis. 85'),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) return null;
                    final n = int.tryParse(v!.trim());
                    return n == null || n < 0 || n > 100 ? 'Isi angka 0 sampai 100.' : null;
                  },
                ),
                const SizedBox(height: 12),
              ],
              MFieldLabel(approve ? 'Catatan' : 'Yang perlu diperbaiki', optional: approve),
              const SizedBox(height: 6),
              TextFormField(
                controller: feedback,
                minLines: 3,
                maxLines: 6,
                maxLength: 5000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: approve ? 'Apresiasi atau masukan.' : 'Jelaskan bagian yang perlu direvisi.',
                  counterText: '',
                ),
                validator: (v) => !approve && (v ?? '').trim().isEmpty ? 'Catatan revisi wajib diisi.' : null,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: approve ? null : FilledButton.styleFrom(backgroundColor: AppTone.orange.icon),
                onPressed: () {
                  if (form.currentState!.validate()) Navigator.pop(context, true);
                },
                icon: Icon(approve ? Icons.check_circle_rounded : Icons.replay_rounded),
                label: Text(approve ? 'Setujui' : 'Kirim revisi'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true) return;
    await _run(
      () => _service.review(card.id, approve: approve, score: int.tryParse(score.text.trim()), feedback: feedback.text),
      success: approve ? 'Tugas disetujui.' : 'Revisi dikirim ke intern.',
    );
  }

  Future<void> _move(WsStatus to) => _run(() => _service.updateStatus(widget.taskId, to), success: 'Status diubah ke ${to.label}.');

  /// Intern mengirim hasil ke Review: catatan dan tautan hasil opsional.
  Future<void> _submitForReview() async {
    final note = TextEditingController();
    final link = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Kirim untuk review', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Mentor akan menilai hasil kerja Anda.', style: TextStyle(fontSize: 12.5, color: AppColors.outline)),
            const SizedBox(height: 16),
            const MFieldLabel('Tautan hasil', optional: true),
            const SizedBox(height: 6),
            TextField(
              controller: link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(hintText: 'https://github.com/…', prefixIcon: Icon(Icons.link_rounded)),
            ),
            const SizedBox(height: 12),
            const MFieldLabel('Catatan untuk mentor', optional: true),
            const SizedBox(height: 6),
            TextField(
              controller: note,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Ringkasan pekerjaan, kendala, dsb.'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.send_rounded),
              label: const Text('Kirim'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _run(
      () => _service.updateStatus(widget.taskId, WsStatus.review, note: note.text, resultLink: link.text),
      success: 'Tugas dikirim untuk review.',
    );
  }

  /// Pilihan status lain (mis. kembali ke To Do). Selesai/Revisi milik mentor lewat review.
  Future<void> _pickStatus(WsTask card) async {
    final targets = card.allowedTargets.where((s) => s != WsStatus.done && s != WsStatus.revision).toList();
    final picked = await showModalBottomSheet<WsStatus>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Pindahkan ke', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ),
            for (final s in targets)
              ListTile(
                leading: Icon(s.icon, color: s.tone.icon),
                title: Text(s.label),
                onTap: () => Navigator.pop(context, s),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null) return;
    if (picked == WsStatus.review && !card.can.review) {
      await _submitForReview();
    } else {
      await _move(picked);
    }
  }

  Future<void> _toggle(WsChecklistItem item, bool value) async {
    final task = _task;
    if (task == null) return;
    // Optimistis: langsung dicentang, dikembalikan bila server menolak.
    setState(() => _task = task.copyWith(checklist: [for (final i in task.checklist) i.id == item.id ? i.copyWith(isDone: value) : i]));
    try {
      await _service.toggleChecklist(widget.taskId, item.id, value);
      _changed = true;
    } catch (e) {
      if (!mounted) return;
      setState(() => _task = task);
      wsToast(context, WorkspaceService.errorMessage(e));
    }
  }

  Future<void> _sendComment() async {
    final body = _comment.text.trim();
    final task = _task;
    if (body.isEmpty || task == null || _sendingComment) return;
    setState(() => _sendingComment = true);
    try {
      final comment = await _service.comment(widget.taskId, body);
      if (!mounted) return;
      _comment.clear();
      FocusScope.of(context).unfocus();
      _changed = true;
      setState(() => _task = task.copyWith(comments: [...task.comments, comment]));
    } catch (e) {
      if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = _task;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(task?.card.code ?? 'Detail Tugas'),
          actions: [
            if (task != null && task.card.can.update)
              IconButton(tooltip: 'Ubah tugas', onPressed: _busy ? null : () => _edit(task), icon: const Icon(Icons.edit_rounded)),
            if (task != null && (task.card.can.assign || task.card.can.extendDeadline || task.card.can.delete))
              PopupMenuButton<String>(
                enabled: !_busy,
                onSelected: (a) => _menu(a, task),
                itemBuilder: (_) => [
                  if (task.card.can.assign)
                    const PopupMenuItem(value: 'assignees', child: ListTile(leading: Icon(Icons.group_add_rounded), title: Text('Penanggung jawab'))),
                  if (task.card.can.extendDeadline)
                    const PopupMenuItem(value: 'deadline', child: ListTile(leading: Icon(Icons.more_time_rounded), title: Text('Perpanjang deadline'))),
                  if (task.card.can.delete)
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline_rounded, color: AppColors.error),
                        title: Text('Hapus tugas', style: TextStyle(color: AppColors.error)),
                      ),
                    ),
                ],
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : task == null
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      MEmpty(
                        icon: Icons.cloud_off_rounded,
                        title: 'Tugas belum bisa dimuat',
                        subtitle: _error,
                        action: FilledButton(onPressed: _load, child: const Text('Coba lagi')),
                      ),
                    ],
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      children: [
                        _header(task),
                        const SizedBox(height: 12),
                        _actions(task.card),
                        _info(task),
                        if (task.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          MCard(
                            icon: Icons.notes_rounded,
                            tone: AppTone.slate,
                            title: 'Deskripsi',
                            child: SelectableText(task.description.trim(), style: const TextStyle(fontSize: 13.5, height: 1.5)),
                          ),
                        ],
                        if (task.checklist.isNotEmpty) ...[const SizedBox(height: 12), _checklist(task)],
                        if (task.resultLinks.isNotEmpty || task.attachments.isNotEmpty) ...[const SizedBox(height: 12), _results(task)],
                        if (task.feedback != null && task.feedback!.trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          MCard(
                            icon: Icons.rate_review_rounded,
                            tone: AppTone.violet,
                            title: 'Catatan mentor',
                            trailing: task.score != null ? MBadge.tone('Nilai ${task.score}', AppTone.green) : null,
                            child: Text(task.feedback!.trim(), style: const TextStyle(fontSize: 13.5, height: 1.5)),
                          ),
                        ],
                        const SizedBox(height: 12),
                        _comments(task),
                        if (task.activities.isNotEmpty) ...[const SizedBox(height: 12), _activities(task)],
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _header(WsTaskDetail task) {
    final t = task.card;
    return MHero.tone(
      t.status.tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              WsStatusBadge(t.status),
              WsPriorityBadge(t.priority),
              if (t.isOverdue) MBadge.tone('Terlambat', AppTone.rose, icon: Icons.alarm_off_rounded),
            ],
          ),
          const SizedBox(height: 10),
          Text(t.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.3, color: Color(0xFF0F172A))),
          const SizedBox(height: 4),
          Text(task.workspaceName, style: const TextStyle(fontSize: 12.5, color: Color(0xFF55637A))),
          if (t.labels.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [for (final l in t.labels) MBadge(text: l.name, background: l.color.withValues(alpha: 0.14), foreground: l.color)],
            ),
          ],
        ],
      ),
    );
  }

  /// Tombol utama sesuai status (meniru `primaryActions` di task-detail.js web).
  Widget _actions(WsTask t) {
    final buttons = <Widget>[];
    String? note;

    if (t.can.move && !t.can.review) {
      if (t.status == WsStatus.review) {
        note = 'Menunggu penilaian mentor.';
      } else if (t.status == WsStatus.done) {
        note = 'Tugas selesai dan sudah dinilai mentor.';
      } else if (t.submitLocked && t.status == WsStatus.inProgress) {
        note = _lockNote;
      } else {
        final primary = switch (t.status) {
          WsStatus.todo => ('Mulai kerjakan', Icons.play_arrow_rounded, () => _move(WsStatus.inProgress)),
          WsStatus.inProgress => ('Kirim untuk review', Icons.send_rounded, _submitForReview),
          WsStatus.revision => ('Perbaiki sekarang', Icons.build_rounded, () => _move(WsStatus.inProgress)),
          _ => null,
        };
        if (primary != null) {
          buttons.add(Expanded(
            child: FilledButton.icon(onPressed: _busy ? null : primary.$3, icon: Icon(primary.$2), label: Text(primary.$1)),
          ));
        }
        if (t.submitLocked) note = _lockNote;
      }
    } else if (!t.can.move && t.status != WsStatus.done) {
      note = t.can.review ? null : 'Tugas ini tidak di-assign ke Anda.';
    }

    if (t.can.review && t.status == WsStatus.review) {
      buttons
        ..clear()
        ..add(Expanded(
          child: FilledButton.icon(
            onPressed: _busy ? null : () => _review(t, approve: true),
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('Setujui'),
          ),
        ))
        ..add(const SizedBox(width: 8))
        ..add(Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppTone.orange.fg),
            onPressed: _busy ? null : () => _review(t, approve: false),
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Revisi'),
          ),
        ));
      note = 'Hasil dikirim intern, menunggu penilaian Anda.';
    }

    final others = t.allowedTargets.where((s) => s != WsStatus.done && s != WsStatus.revision).toList();
    if (others.isNotEmpty) {
      if (buttons.isNotEmpty) buttons.add(const SizedBox(width: 8));
      buttons.add(OutlinedButton.icon(
        onPressed: _busy ? null : () => _pickStatus(t),
        icon: const Icon(Icons.swap_horiz_rounded),
        label: const Text('Status'),
      ));
    }

    if (buttons.isEmpty && note == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (buttons.isNotEmpty) Row(children: buttons),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
          if (note != null)
            Padding(
              padding: EdgeInsets.only(top: buttons.isEmpty ? 0 : 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.outline),
                  const SizedBox(width: 6),
                  Expanded(child: Text(note, style: const TextStyle(fontSize: 12.5, color: AppColors.outline, height: 1.4))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _info(WsTaskDetail task) {
    final t = task.card;
    Widget row(IconData icon, String label, Widget value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 17, color: AppColors.outline),
              const SizedBox(width: 10),
              SizedBox(width: 96, child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.outline))),
              Expanded(child: value),
            ],
          ),
        );
    return MCard(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          row(Icons.event_rounded, 'Deadline', Align(alignment: Alignment.centerLeft, child: WsDueText(dueAt: t.dueAt, overdue: t.isOverdue, finished: t.status == WsStatus.done))),
          row(
            Icons.group_outlined,
            'Dikerjakan',
            t.assignees.isEmpty
                ? const Text('Belum dibagi', style: TextStyle(fontSize: 13, color: AppColors.outline))
                : Text(t.assignees.map((a) => a.name).join(', '), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          if (task.creator != null)
            row(Icons.person_outline_rounded, 'Dibuat oleh', Text(task.creator!.name, style: const TextStyle(fontSize: 13))),
          if (t.completedAt != null)
            row(Icons.task_alt_rounded, 'Selesai', Text(WsDueText.format(t.completedAt!), style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _checklist(WsTaskDetail task) {
    final done = task.checklist.where((i) => i.isDone).length;
    final editable = task.canUpdateChecklist;
    return MCard(
      icon: Icons.checklist_rounded,
      tone: AppTone.green,
      title: 'Checklist',
      trailing: MBadge.tone('$done/${task.checklist.length}', AppTone.green),
      padding: const EdgeInsets.fromLTRB(8, 14, 16, 10),
      child: Column(
        children: [
          for (final item in task.checklist)
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              value: item.isDone,
              onChanged: editable ? (v) => _toggle(item, v ?? false) : null,
              title: Text(
                item.content,
                style: TextStyle(
                  fontSize: 13.5,
                  decoration: item.isDone ? TextDecoration.lineThrough : null,
                  color: item.isDone ? AppColors.outline : AppColors.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _results(WsTaskDetail task) {
    return MCard(
      icon: Icons.inventory_2_outlined,
      tone: AppTone.teal,
      title: 'Hasil & lampiran',
      padding: const EdgeInsets.fromLTRB(8, 14, 16, 10),
      child: Column(
        children: [
          for (final link in task.resultLinks)
            ListTile(
              dense: true,
              leading: const Icon(Icons.link_rounded, color: AppColors.primary),
              title: Text(link.label ?? link.url, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: link.label != null ? Text(link.url, maxLines: 1, overflow: TextOverflow.ellipsis) : null,
              onTap: () async {
                final uri = Uri.tryParse(link.url);
                if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                  if (mounted) wsToast(context, 'Tautan tidak dapat dibuka.');
                }
              },
            ),
          for (final file in task.attachments)
            ListTile(
              dense: true,
              leading: const Icon(Icons.attach_file_rounded, color: AppColors.outline),
              title: Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(file.sizeLabel),
            ),
        ],
      ),
    );
  }

  Widget _comments(WsTaskDetail task) {
    final canComment = task.card.can.comment;
    return MCard(
      icon: Icons.forum_outlined,
      tone: AppTone.blue,
      title: 'Komentar',
      trailing: task.comments.isNotEmpty ? MBadge.tone('${task.comments.length}', AppTone.blue) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (task.comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('Belum ada komentar.', style: TextStyle(fontSize: 13, color: AppColors.outline)),
            ),
          for (final c in task.comments)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.user != null) WsAvatar(c.user!, size: 32) else const CircleAvatar(radius: 16),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.user?.name ?? 'Simagang',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (c.createdAt != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                DateFormat('d MMM, HH:mm', 'id').format(c.createdAt!),
                                style: const TextStyle(fontSize: 11, color: AppColors.outline),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.isDeleted ? 'Komentar ini telah dihapus' : c.body,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            fontStyle: c.isDeleted ? FontStyle.italic : null,
                            color: c.isDeleted ? AppColors.outline : AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (canComment) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _comment,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Tulis komentar…', isDense: true),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: 'Kirim komentar',
                  onPressed: _sendingComment ? null : _sendComment,
                  icon: _sendingComment
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, size: 20),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _activities(WsTaskDetail task) {
    return MCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: const MIconChip(icon: Icons.history_rounded, tone: AppTone.slate, size: 32),
          title: const Text('Riwayat', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            for (final a in task.activities.take(30))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Icon(Icons.circle, size: 7, color: AppColors.outlineVariant),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: a.user?.name ?? 'Sistem', style: const TextStyle(fontWeight: FontWeight.w700)),
                            TextSpan(text: ' ${a.description}'),
                            if (a.createdAt != null)
                              TextSpan(
                                text: ' · ${DateFormat('d MMM, HH:mm', 'id').format(a.createdAt!)}',
                                style: const TextStyle(color: AppColors.outline),
                              ),
                          ],
                        ),
                        style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
