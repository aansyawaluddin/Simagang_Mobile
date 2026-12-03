import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/workspace_models.dart';
import '../data/workspace_service.dart';
import '../widgets/ws_widgets.dart';
import 'channel_chat_page.dart';
import 'group_form_page.dart';
import 'task_detail_page.dart';
import 'task_form_page.dart';

/// Isi satu kelompok: tugas (dengan filter status), chat channel, dan anggota.
/// Mengembalikan `true` saat ditutup bila kelompok berubah (dibuat/diubah/selesai).
class WorkspaceDetailPage extends StatefulWidget {
  final WsWorkspace workspace;
  const WorkspaceDetailPage({super.key, required this.workspace});

  @override
  State<WorkspaceDetailPage> createState() => _WorkspaceDetailPageState();
}

/// Filter daftar tugas. `null` pada [status] = semua tugas yang belum selesai.
typedef _Filter = ({String label, WsStatus? status});

class _WorkspaceDetailPageState extends State<WorkspaceDetailPage> with SingleTickerProviderStateMixin {
  final _service = WorkspaceService();
  late final TabController _tabs = TabController(length: 3, vsync: this)..addListener(_onTab);
  bool _groupChanged = false;

  late WsWorkspace _workspace = widget.workspace;
  WsWorkspaceDetail? _detail;
  List<WsTask> _tasks = [];
  bool _loading = true;
  String? _error;

  WsStatus? _status;
  bool _mineOnly = false;

  static final List<_Filter> _filters = [
    (label: 'Aktif', status: null),
    for (final s in WsStatus.values) (label: s.label, status: s),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _onTab() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([_service.workspace(_workspace.id), _service.tasks(_workspace.id)]);
      if (!mounted) return;
      setState(() {
        _detail = results[0] as WsWorkspaceDetail;
        _workspace = _detail!.workspace;
        _tasks = results[1] as List<WsTask>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openTask(WsTask task) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskDetailPage(taskId: task.id, workspace: _detail)),
    );
    if (changed == true && mounted) _load();
  }

  Future<void> _newTask() async {
    final detail = _detail;
    if (detail == null) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskFormPage(workspaceId: _workspace.id, workspace: detail)),
    );
    if (saved == true && mounted) {
      wsToast(context, 'Tugas dibuat.');
      _load();
    }
  }

  Future<void> _openChannel(WsChannel channel) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ChannelChatPage(channel: channel)));
    if (mounted) _load(); // segarkan jumlah belum dibaca
  }

  Future<void> _groupAction(String action) async {
    switch (action) {
      case 'edit':
        final saved = await Navigator.push<WsWorkspace>(context, MaterialPageRoute(builder: (_) => GroupFormPage(group: _workspace)));
        if (saved != null && mounted) {
          _groupChanged = true;
          setState(() => _workspace = saved);
          wsToast(context, 'Kelompok diperbarui.');
        }
      case 'members':
        if (await showAddMembersSheet(context, _workspace) && mounted) {
          _groupChanged = true;
          wsToast(context, 'Anggota ditambahkan.');
          _load();
        }
      case 'finish':
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Tandai kelompok selesai?'),
            content: Text(
              '${_workspace.name} akan diarsipkan: tugas dan chat menjadi hanya baca, dan anggotanya bisa dimasukkan ke kelompok lain.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Tandai selesai')),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        try {
          final saved = await _service.updateGroup(_workspace.id, finish: true);
          if (!mounted) return;
          _groupChanged = true;
          setState(() => _workspace = saved);
          wsToast(context, 'Kelompok ditandai selesai.');
          _load();
        } catch (e) {
          if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
        }
    }
  }

  List<WsTask> _visible(int? myUserId) {
    final list = _tasks.where((t) {
      if (_mineOnly && !t.isAssignedTo(myUserId)) return false;
      return _status == null ? t.status != WsStatus.done : t.status == _status;
    }).toList();
    // Terlambat dulu, lalu deadline terdekat; tanpa deadline di akhir. Selesai: terbaru dulu.
    list.sort((a, b) {
      if (_status == WsStatus.done) return (b.completedAt ?? DateTime(0)).compareTo(a.completedAt ?? DateTime(0));
      if (a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
      if (a.dueAt == null || b.dueAt == null) return a.dueAt == null ? (b.dueAt == null ? 0 : 1) : -1;
      return a.dueAt!.compareTo(b.dueAt!);
    });
    return list;
  }

  int _count(WsStatus? status, int? myUserId) => _tasks
      .where((t) => (!_mineOnly || t.isAssignedTo(myUserId)) && (status == null ? t.status != WsStatus.done : t.status == status))
      .length;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final myUserId = int.tryParse('${auth.user?['id'] ?? ''}');
    final isIntern = !auth.isMentor;

    final w = _workspace;
    final manage = [
      if (w.canRename) const PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_rounded), title: Text('Ubah nama & warna'))),
      if (w.canAddMembers) const PopupMenuItem(value: 'members', child: ListTile(leading: Icon(Icons.person_add_alt_1_rounded), title: Text('Tambah anggota'))),
      if (w.canFinish && !w.isReadOnly)
        const PopupMenuItem(value: 'finish', child: ListTile(leading: Icon(Icons.flag_rounded), title: Text('Tandai selesai'))),
    ];
    final unread = (_detail?.channels ?? const <WsChannel>[]).where((c) => !c.isMuted).fold<int>(0, (a, c) => a + c.unreadCount);
    final canCreate = (_detail?.canCreateTask ?? false) && !w.isReadOnly;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _groupChanged);
      },
      child: Scaffold(
        floatingActionButton: _tabs.index == 0 && canCreate
            ? FloatingActionButton.extended(onPressed: _newTask, icon: const Icon(Icons.add_rounded), label: const Text('Tugas baru'))
            : null,
        appBar: AppBar(
          actions: [
            if (manage.isNotEmpty)
              PopupMenuButton<String>(tooltip: 'Kelola kelompok', onSelected: _groupAction, itemBuilder: (_) => manage),
          ],
          titleSpacing: 0,
          title: Row(
            children: [
              WsGroupIcon(_workspace, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_workspace.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      [if (_workspace.teamName != null) _workspace.teamName!, if (_workspace.activeSprintName != null) _workspace.activeSprintName!]
                          .join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.outline, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabs,
            tabs: [
              const Tab(text: 'Tugas'),
              Tab(
                child: Badge(
                  isLabelVisible: unread > 0,
                  label: Text(unread > 99 ? '99+' : '$unread'),
                  offset: const Offset(14, -4),
                  child: const Text('Chat'),
                ),
              ),
              const Tab(text: 'Anggota'),
            ],
          ),
        ),
        body: _loading && _detail == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _detail == null
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      MEmpty(
                        icon: Icons.cloud_off_rounded,
                        title: 'Kelompok belum bisa dimuat',
                        subtitle: _error,
                        action: FilledButton(onPressed: _load, child: const Text('Coba lagi')),
                      ),
                    ],
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _tasksTab(myUserId, isIntern),
                      _chatTab(myUserId),
                      _membersTab(),
                    ],
                  ),
      ),
    );
  }

  Widget _tasksTab(int? myUserId, bool isIntern) {
    final tasks = _visible(myUserId);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (_workspace.isReadOnly)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MBadge.tone('Kelompok sudah selesai · hanya baca', AppTone.slate, icon: Icons.lock_outline_rounded),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in _filters) ...[
                  _FilterChip(
                    label: f.label,
                    count: _count(f.status, myUserId),
                    tone: f.status?.tone ?? wsTone,
                    selected: _status == f.status,
                    onTap: () => setState(() => _status = f.status),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (isIntern)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Hanya tugas saya', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              value: _mineOnly,
              onChanged: (v) => setState(() => _mineOnly = v),
            )
          else
            const SizedBox(height: 12),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: MEmpty(
                icon: Icons.task_alt_rounded,
                title: _status == null ? 'Tidak ada tugas aktif' : 'Tidak ada tugas ${_status!.label}',
                subtitle: _tasks.isEmpty ? 'Tugas dari mentor akan muncul di sini.' : null,
              ),
            )
          else
            for (final t in tasks) ...[_TaskTile(task: t, onTap: () => _openTask(t)), const SizedBox(height: 10)],
        ],
      ),
    );
  }

  Widget _chatTab(int? myUserId) {
    final channels = _detail?.channels ?? const <WsChannel>[];
    return RefreshIndicator(
      onRefresh: _load,
      child: channels.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: const [MEmpty(icon: Icons.forum_outlined, title: 'Belum ada channel')],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              itemCount: channels.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _ChannelTile(channel: channels[i], myUserId: myUserId, onTap: () => _openChannel(channels[i])),
            ),
    );
  }

  Widget _membersTab() {
    final members = _detail?.members ?? const <WsUser>[];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      itemCount: members.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final m = members[i];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: WsAvatar(m, size: 40),
          title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: m.role == 'mentor' ? MBadge.tone('Mentor', AppTone.violet) : null,
        );
      },
    );
  }
}

/// Chip filter status. Gaya sama dengan `MentorChoiceChips` (tulisan gelap di
/// latar lembut saat terpilih) supaya terbaca jelas; jumlah tugas di pil kecil.
class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final AppTone tone;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.count, required this.tone, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? tone.bg : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: selected ? tone.icon : AppColors.cardBorder, width: selected ? 1.5 : 1)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 7, 8, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? tone.fg : AppColors.outline,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                constraints: const BoxConstraints(minWidth: 20),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? tone.icon : AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppColors.outline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final WsTask task;
  final VoidCallback onTap;
  const _TaskTile({required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = task;
    return Material(
      color: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: t.isOverdue ? AppTone.rose.line : AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(t.code, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.outline)),
                  const SizedBox(width: 8),
                  WsStatusBadge(t.status),
                  const Spacer(),
                  if (t.priority == WsPriority.high || t.priority == WsPriority.urgent) WsPriorityBadge(t.priority),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                t.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.onSurface, height: 1.3),
              ),
              if (t.labels.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final l in t.labels)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: l.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
                        child: Text(l.name, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: l.color)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: WsDueText(dueAt: t.dueAt, overdue: t.isOverdue, finished: t.status == WsStatus.done)),
                  if (t.checklistTotal > 0) ...[
                    const Icon(Icons.checklist_rounded, size: 14, color: AppColors.outline),
                    const SizedBox(width: 2),
                    Text('${t.checklistDone}/${t.checklistTotal}', style: const TextStyle(fontSize: 11.5, color: AppColors.outline)),
                    const SizedBox(width: 8),
                  ],
                  if (t.commentsCount > 0) ...[
                    const Icon(Icons.mode_comment_outlined, size: 13, color: AppColors.outline),
                    const SizedBox(width: 2),
                    Text('${t.commentsCount}', style: const TextStyle(fontSize: 11.5, color: AppColors.outline)),
                    const SizedBox(width: 8),
                  ],
                  WsAvatarStack(t.assignees),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelTile extends StatelessWidget {
  final WsChannel channel;
  final int? myUserId;
  final VoidCallback onTap;
  const _ChannelTile({required this.channel, required this.myUserId, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = channel;
    final tone = c.type == 'announcement' ? AppTone.amber : (c.type == 'direct' ? AppTone.blue : wsTone);
    final subtitle = switch (c.type) {
      'announcement' => 'Pengumuman untuk semua peserta',
      'direct' => 'Pesan langsung',
      _ => c.description?.isNotEmpty == true ? c.description! : 'Diskusi kelompok',
    };
    final unread = c.unreadCount > 0 && !c.isMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: MCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          MIconChip(icon: c.icon, tone: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.titleFor(myUserId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.5, fontWeight: unread ? FontWeight.w800 : FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.outline)),
              ],
            ),
          ),
          if (c.isMuted) const Icon(Icons.notifications_off_outlined, size: 18, color: AppColors.outline),
          if (unread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(10)),
              child: Text(c.unreadCount > 99 ? '99+' : '${c.unreadCount}',
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
            ),
        ],
      ),
      ),
    );
  }
}
