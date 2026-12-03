import 'package:flutter/material.dart';
import '../../../shared/theme/app_theme.dart';

/// Model Workspace. Bentuk JSON: `docs/workspace/kontrak-frontend.md` §4 di backend.

DateTime? _date(dynamic value) => value == null ? null : DateTime.tryParse(value.toString())?.toLocal();
int _int(dynamic value) => value is num ? value.toInt() : int.tryParse('${value ?? ''}') ?? 0;
List<Map<String, dynamic>> _maps(dynamic value) =>
    [for (final item in (value as List? ?? const [])) if (item is Map) Map<String, dynamic>.from(item)];

Color _hex(String? hex, Color fallback) {
  final clean = (hex ?? '').replaceFirst('#', '');
  final parsed = clean.length == 6 ? int.tryParse(clean, radix: 16) : null;
  return parsed == null ? fallback : Color(0xFF000000 | parsed);
}

/// Status tugas: urutan sama dengan kolom board web.
enum WsStatus {
  todo('todo', 'To Do', AppTone.slate, Icons.radio_button_unchecked_rounded),
  inProgress('in_progress', 'In Progress', AppTone.blue, Icons.timelapse_rounded),
  review('review', 'Review', AppTone.violet, Icons.rate_review_outlined),
  revision('revision', 'Revisi', AppTone.amber, Icons.replay_rounded),
  done('done', 'Selesai', AppTone.green, Icons.check_circle_rounded);

  const WsStatus(this.value, this.label, this.tone, this.icon);
  final String value;
  final String label;
  final AppTone tone;
  final IconData icon;

  static WsStatus parse(dynamic value) =>
      WsStatus.values.firstWhere((s) => s.value == value?.toString(), orElse: () => WsStatus.todo);
}

enum WsPriority {
  low('low', 'Rendah', AppTone.slate),
  medium('medium', 'Sedang', AppTone.blue),
  high('high', 'Tinggi', AppTone.orange),
  urgent('urgent', 'Urgent', AppTone.rose);

  const WsPriority(this.value, this.label, this.tone);
  final String value;
  final String label;
  final AppTone tone;

  static WsPriority parse(dynamic value) =>
      WsPriority.values.firstWhere((p) => p.value == value?.toString(), orElse: () => WsPriority.medium);
}

class WsUser {
  final int id;
  final String name;

  /// admin | mentor | intern
  final String role;
  final String? avatarUrl;

  const WsUser({required this.id, required this.name, required this.role, this.avatarUrl});

  static WsUser? fromJson(dynamic json) {
    if (json is! Map) return null;
    return WsUser(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'intern',
      avatarUrl: json['avatar_url']?.toString(),
    );
  }

  /// Penanggung jawab tugas (InternMini): `id` = interns.id, `user_id` = users.id.
  static WsUser fromIntern(Map<String, dynamic> json) => WsUser(
        id: _int(json['user_id']),
        name: json['name']?.toString() ?? '',
        role: 'intern',
        avatarUrl: json['avatar_url']?.toString(),
      );

  String get roleLabel => switch (role) { 'admin' => 'Admin', 'mentor' => 'Mentor', _ => 'Peserta' };
}

class WsLabel {
  final int id;
  final String name;
  final Color color;
  const WsLabel(this.id, this.name, this.color);

  factory WsLabel.fromJson(Map<String, dynamic> json) =>
      WsLabel(_int(json['id']), json['name']?.toString() ?? '', _hex(json['color']?.toString(), AppColors.outline));
}

/// Intern yang bisa di-assign / anggota roster: [id] = interns.id (dipakai API tugas & kelompok).
class WsIntern {
  final int id;
  final int userId;
  final String name;
  final String? avatarUrl;

  /// Roster mentor: kelompok aktif intern ini (null = belum berkelompok).
  final String? groupName;
  const WsIntern({required this.id, required this.userId, required this.name, this.avatarUrl, this.groupName});

  factory WsIntern.fromJson(Map<String, dynamic> json) => WsIntern(
        id: _int(json['id']),
        userId: _int(json['user_id']),
        name: json['name']?.toString() ?? '',
        avatarUrl: json['avatar_url']?.toString(),
        groupName: (json['group'] as Map?)?['name']?.toString(),
      );

  WsUser get asUser => WsUser(id: userId, name: name, role: 'intern', avatarUrl: avatarUrl);
}

class WsSprint {
  final int id;
  final String name;

  /// planned | active | completed
  final String status;
  const WsSprint({required this.id, required this.name, required this.status});

  factory WsSprint.fromJson(Map<String, dynamic> json) =>
      WsSprint(id: _int(json['id']), name: json['name']?.toString() ?? '', status: json['status']?.toString() ?? 'planned');
}

/// Warna kelompok yang kontrasnya cukup untuk teks putih (sama dengan groups.js web).
const List<String> wsGroupColors = ['#4f46e5', '#2563eb', '#0f766e', '#15803d', '#a16207', '#c2410c', '#be185d', '#7c3aed'];

Color wsHexColor(String hex) => _hex(hex, AppColors.primary);

String wsColorHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

class WsWorkspace {
  final int id;
  final String name;
  final String? description;
  final Color color;
  final String? teamName;
  final WsUser? mentor;
  final bool isArchived;
  final bool isReadOnly;
  final Map<WsStatus, int> stats;
  final int late;
  final int unreadMessages;
  final int membersCount;
  final String? activeSprintName;
  final String? nextDeadlineTitle;
  final DateTime? nextDeadlineAt;
  final int overdueCount;
  final int dueSoonCount;
  final bool canRename;
  final bool canAddMembers;
  final bool canFinish;

  const WsWorkspace({
    required this.id,
    required this.name,
    this.description,
    required this.color,
    this.teamName,
    this.mentor,
    required this.isArchived,
    required this.isReadOnly,
    required this.stats,
    required this.late,
    required this.unreadMessages,
    required this.membersCount,
    this.activeSprintName,
    this.nextDeadlineTitle,
    this.nextDeadlineAt,
    required this.overdueCount,
    required this.dueSoonCount,
    this.canRename = false,
    this.canAddMembers = false,
    this.canFinish = false,
  });

  int get activeTasks => stats.entries.where((e) => e.key != WsStatus.done).fold(0, (sum, e) => sum + e.value);
  int get totalTasks => stats.values.fold(0, (sum, v) => sum + v);

  factory WsWorkspace.fromJson(Map<String, dynamic> json) {
    final stats = Map<String, dynamic>.from(json['stats'] as Map? ?? const {});
    final deadline = json['deadline'] is Map ? Map<String, dynamic>.from(json['deadline'] as Map) : null;
    final next = deadline?['next'] is Map ? Map<String, dynamic>.from(deadline!['next'] as Map) : null;
    final sprint = json['active_sprint'] is Map ? json['active_sprint'] as Map : null;
    return WsWorkspace(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      color: _hex(json['color']?.toString(), AppColors.primary),
      teamName: (json['team'] as Map?)?['name']?.toString(),
      mentor: WsUser.fromJson(json['mentor']),
      isArchived: json['is_archived'] == true,
      isReadOnly: json['is_read_only'] == true,
      stats: {for (final s in WsStatus.values) s: _int(stats[s.value])},
      late: _int(stats['late']),
      unreadMessages: _int(json['unread_messages']),
      membersCount: _int(json['members_count']),
      activeSprintName: sprint?['name']?.toString(),
      nextDeadlineTitle: next == null ? null : '${next['code'] ?? ''} ${next['title'] ?? ''}'.trim(),
      nextDeadlineAt: _date(next?['due_at']),
      overdueCount: _int(deadline?['overdue_count']),
      dueSoonCount: _int(deadline?['due_soon_count']),
      canRename: (json['can'] as Map?)?['rename'] == true,
      canAddMembers: (json['can'] as Map?)?['add_members'] == true,
      canFinish: (json['can'] as Map?)?['finish'] == true,
    );
  }
}

/// Izin per tugas dari Policy server (`can`). Aplikasi tidak menebak dari peran.
class WsTaskCan {
  final bool update, move, review, delete, comment, assign, extendDeadline;
  const WsTaskCan({
    this.update = false,
    this.move = false,
    this.review = false,
    this.delete = false,
    this.comment = false,
    this.assign = false,
    this.extendDeadline = false,
  });

  factory WsTaskCan.fromJson(dynamic json) {
    final m = json is Map ? json : const {};
    bool b(String k) => m[k] == true;
    return WsTaskCan(
      update: b('update'),
      move: b('move'),
      review: b('review'),
      delete: b('delete'),
      comment: b('comment'),
      assign: b('assign'),
      extendDeadline: b('extend_deadline'),
    );
  }
}

class WsTask {
  final int id;
  final int workspaceId;
  final String code;
  final String title;
  final WsStatus status;
  final WsPriority priority;
  final DateTime? dueAt;
  final DateTime? completedAt;
  final bool isLate;
  final List<WsLabel> labels;
  final List<WsUser> assignees;

  /// interns.id penanggung jawab (untuk form & atur penanggung jawab).
  final List<int> assigneeInternIds;
  final int checklistDone;
  final int checklistTotal;
  final int commentsCount;
  final int attachmentsCount;
  final WsTaskCan can;

  const WsTask({
    required this.id,
    required this.workspaceId,
    required this.code,
    required this.title,
    required this.status,
    required this.priority,
    this.dueAt,
    this.completedAt,
    required this.isLate,
    required this.labels,
    required this.assignees,
    required this.assigneeInternIds,
    required this.checklistDone,
    required this.checklistTotal,
    required this.commentsCount,
    required this.attachmentsCount,
    required this.can,
  });

  /// Lewat deadline dan belum dikirim/selesai (sama dengan `WS.tasks.unfinished` di web).
  bool get isOverdue {
    if (status == WsStatus.review || status == WsStatus.done) return false;
    return isLate || (dueAt != null && dueAt!.isBefore(DateTime.now()));
  }

  /// Intern yang di-assign tidak bisa lagi mengirim hasil bila deadline lewat.
  bool get submitLocked => isOverdue && can.move && !can.review;

  bool isAssignedTo(int? userId) => userId != null && assignees.any((a) => a.id == userId);

  /// Status tujuan yang boleh dipilih (meniru `WS.tasks.allowedTargets` di web).
  /// Selesai/Revisi untuk reviewer lewat dialog review, bukan pindah biasa.
  List<WsStatus> get allowedTargets {
    if (!can.move) return const [];
    if (can.review) return WsStatus.values.where((s) => s != status).toList();
    if (status == WsStatus.review || status == WsStatus.done) return const [];
    final targets = submitLocked ? [WsStatus.todo, WsStatus.inProgress] : [WsStatus.todo, WsStatus.inProgress, WsStatus.review];
    return targets.where((s) => s != status).toList();
  }

  factory WsTask.fromJson(Map<String, dynamic> json) {
    final checklist = json['checklist'] is Map ? json['checklist'] as Map : const {};
    return WsTask(
      id: _int(json['id']),
      workspaceId: _int(json['workspace_id']),
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      status: WsStatus.parse(json['status']),
      priority: WsPriority.parse(json['priority']),
      dueAt: _date(json['due_at']),
      completedAt: _date(json['completed_at']),
      isLate: json['is_late'] == true,
      labels: _maps(json['labels']).map(WsLabel.fromJson).toList(),
      assignees: _maps(json['assignees']).map(WsUser.fromIntern).toList(),
      assigneeInternIds: _maps(json['assignees']).map((a) => _int(a['id'])).toList(),
      checklistDone: _int(checklist['done']),
      checklistTotal: _int(checklist['total']),
      commentsCount: _int(json['comments_count']),
      attachmentsCount: _int(json['attachments_count']),
      can: WsTaskCan.fromJson(json['can']),
    );
  }
}

class WsChecklistItem {
  final int id;
  final String content;
  final bool isDone;
  const WsChecklistItem({required this.id, required this.content, required this.isDone});

  WsChecklistItem copyWith({bool? isDone}) => WsChecklistItem(id: id, content: content, isDone: isDone ?? this.isDone);
}

class WsComment {
  final int id;
  final WsUser? user;
  final String body;
  final DateTime? createdAt;
  final bool isDeleted;
  const WsComment({required this.id, this.user, required this.body, this.createdAt, required this.isDeleted});

  factory WsComment.fromJson(Map<String, dynamic> json) => WsComment(
        id: _int(json['id']),
        user: WsUser.fromJson(json['user']),
        body: json['body']?.toString() ?? '',
        createdAt: _date(json['created_at']),
        isDeleted: json['is_deleted'] == true,
      );
}

class WsActivity {
  final WsUser? user;
  final String action;
  final Map<String, dynamic> meta;
  final DateTime? createdAt;
  const WsActivity({this.user, required this.action, required this.meta, this.createdAt});

  factory WsActivity.fromJson(Map<String, dynamic> json) => WsActivity(
        user: WsUser.fromJson(json['user']),
        action: json['action']?.toString() ?? '',
        meta: json['meta'] is Map ? Map<String, dynamic>.from(json['meta'] as Map) : const {},
        createdAt: _date(json['created_at']),
      );

  /// Kalimat aktivitas (meniru `WS.activity.describe` di web).
  String get description {
    String status(dynamic v) => WsStatus.parse(v).label;
    return switch (action) {
      'created' => 'membuat tugas',
      'updated' => 'mengubah tugas',
      'commented' => 'menambahkan komentar',
      'status_changed' => 'memindahkan dari ${status(meta['from'])} ke ${status(meta['to'])}',
      'assigned' => meta['assignee'] != null ? 'menugaskan ${meta['assignee']}' : 'mengubah penanggung jawab',
      'unassigned' => 'melepas ${meta['assignee'] ?? 'penanggung jawab'}',
      'reviewed' => meta['decision'] == 'revision'
          ? 'meminta revisi'
          : 'menyetujui tugas${meta['score'] != null ? ' (nilai ${meta['score']})' : ''}',
      'attachment_added' => 'melampirkan ${meta['file'] ?? 'berkas'}',
      'marked_late' => 'menandai tugas terlambat',
      _ => action.replaceAll('_', ' '),
    };
  }
}

class WsAttachment {
  final int id;
  final String name;
  final int size;
  const WsAttachment({required this.id, required this.name, required this.size});

  factory WsAttachment.fromJson(Map<String, dynamic> json) =>
      WsAttachment(id: _int(json['id']), name: json['original_name']?.toString() ?? 'Berkas', size: _int(json['size']));

  String get sizeLabel {
    if (size >= 1024 * 1024) return '${(size / 1024 / 1024).toStringAsFixed(1)} MB';
    if (size >= 1024) return '${(size / 1024).round()} KB';
    return '$size B';
  }
}

class WsTaskDetail {
  final WsTask card;
  final String description;
  final DateTime? startAt;
  final int? sprintId;
  final WsUser? creator;
  final String workspaceName;
  final List<WsChecklistItem> checklist;
  final List<({String url, String? label})> resultLinks;
  final int? score;
  final String? feedback;
  final List<WsComment> comments;
  final List<WsActivity> activities;
  final List<WsAttachment> attachments;
  final bool canUpdateChecklist;

  const WsTaskDetail({
    required this.card,
    required this.description,
    this.startAt,
    this.sprintId,
    this.creator,
    required this.workspaceName,
    required this.checklist,
    required this.resultLinks,
    this.score,
    this.feedback,
    required this.comments,
    required this.activities,
    required this.attachments,
    required this.canUpdateChecklist,
  });

  WsTaskDetail copyWith({List<WsChecklistItem>? checklist, List<WsComment>? comments}) => WsTaskDetail(
        card: card,
        description: description,
        startAt: startAt,
        sprintId: sprintId,
        creator: creator,
        workspaceName: workspaceName,
        checklist: checklist ?? this.checklist,
        resultLinks: resultLinks,
        score: score,
        feedback: feedback,
        comments: comments ?? this.comments,
        activities: activities,
        attachments: attachments,
        canUpdateChecklist: canUpdateChecklist,
      );

  factory WsTaskDetail.fromJson(Map<String, dynamic> json, {int? viewerUserId}) {
    final card = WsTask.fromJson(json);
    return WsTaskDetail(
      card: card,
      description: json['description']?.toString() ?? '',
      startAt: _date(json['start_at']),
      sprintId: json['sprint_id'] == null ? null : _int(json['sprint_id']),
      creator: WsUser.fromJson(json['creator']),
      workspaceName: (json['workspace'] as Map?)?['name']?.toString() ?? '',
      checklist: [
        for (final item in _maps(json['checklist_items']))
          WsChecklistItem(id: _int(item['id']), content: item['content']?.toString() ?? '', isDone: item['is_done'] == true),
      ],
      resultLinks: [
        for (final link in _maps(json['result_links']))
          (url: link['url']?.toString() ?? '', label: link['label']?.toString()),
      ],
      score: json['score'] == null ? null : _int(json['score']),
      feedback: json['feedback']?.toString(),
      comments: _maps(json['comments']).map(WsComment.fromJson).toList(),
      activities: _maps(json['activities']).map(WsActivity.fromJson).toList(),
      attachments: _maps(json['attachments']).map(WsAttachment.fromJson).toList(),
      // Policy updateChecklist: mentor workspace, atau intern yang di-assign (server tetap memeriksa).
      canUpdateChecklist: card.can.review || (card.can.move && card.isAssignedTo(viewerUserId)),
    );
  }
}

/// Channel chat Workspace. `type`: announcement | team | topic | direct.
class WsChannel {
  final int id;
  final int? workspaceId;
  final String name;
  final String type;
  final String? description;
  final bool isArchived;
  final bool isMuted;
  final int unreadCount;
  final int? lastReadMessageId;
  final bool canPost;
  final List<WsUser> members;

  const WsChannel({
    required this.id,
    this.workspaceId,
    required this.name,
    required this.type,
    this.description,
    required this.isArchived,
    required this.isMuted,
    required this.unreadCount,
    this.lastReadMessageId,
    required this.canPost,
    required this.members,
  });

  /// Judul tampilan: DM memakai nama lawan bicara, lainnya `#nama`.
  String titleFor(int? myUserId) {
    if (type == 'direct' && members.isNotEmpty) {
      final others = members.where((m) => m.id != myUserId).map((m) => m.name).toList();
      return others.isEmpty ? name : others.join(' & ');
    }
    return '#$name';
  }

  IconData get icon => switch (type) {
        'announcement' => Icons.campaign_rounded,
        'direct' => Icons.person_rounded,
        _ => Icons.tag_rounded,
      };

  /// Channel realtime backend: channel global (#pengumuman) di `announcements`, sisanya `workspace.{id}`.
  String get realtimeChannel => workspaceId == null ? 'announcements' : 'workspace.$workspaceId';

  factory WsChannel.fromJson(Map<String, dynamic> json) => WsChannel(
        id: _int(json['id']),
        workspaceId: json['workspace_id'] == null ? null : _int(json['workspace_id']),
        name: json['name']?.toString() ?? '',
        type: json['type']?.toString() ?? 'topic',
        description: json['description']?.toString(),
        isArchived: json['is_archived'] == true,
        isMuted: json['is_muted'] == true,
        unreadCount: _int(json['unread_count']),
        lastReadMessageId: json['last_read_message_id'] == null ? null : _int(json['last_read_message_id']),
        canPost: (json['can'] as Map?)?['post'] == true,
        members: _maps(json['members']).map(WsUser.fromJson).whereType<WsUser>().toList(),
      );
}

class WsMessage {
  final int id;
  final int channelId;
  final int? parentId;

  /// null = pesan sistem ("Simagang").
  final WsUser? user;
  final String body;
  final bool isDeleted;
  final bool isPinned;
  final bool edited;
  final DateTime createdAt;
  final int replyCount;
  final int attachmentsCount;
  final bool canEdit;
  final bool canDelete;

  const WsMessage({
    required this.id,
    required this.channelId,
    this.parentId,
    this.user,
    required this.body,
    required this.isDeleted,
    required this.isPinned,
    required this.edited,
    required this.createdAt,
    required this.replyCount,
    required this.attachmentsCount,
    required this.canEdit,
    required this.canDelete,
  });

  factory WsMessage.fromJson(Map<String, dynamic> json) {
    final can = json['can'] is Map ? json['can'] as Map : const {};
    return WsMessage(
      id: _int(json['id']),
      channelId: _int(json['channel_id']),
      parentId: json['parent_id'] == null ? null : _int(json['parent_id']),
      user: WsUser.fromJson(json['user']),
      body: json['body']?.toString() ?? '',
      isDeleted: json['is_deleted'] == true,
      isPinned: json['is_pinned'] == true,
      edited: json['edited_at'] != null,
      createdAt: _date(json['created_at']) ?? DateTime.now(),
      replyCount: _int(json['reply_count']),
      attachmentsCount: (json['attachments'] as List?)?.length ?? 0,
      canEdit: can['edit'] == true,
      canDelete: can['delete'] == true,
    );
  }
}
