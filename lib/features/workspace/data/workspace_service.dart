import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';
import 'workspace_models.dart';

/// Isi satu kelompok: info, anggota, channel, dan data untuk form tugas.
class WsWorkspaceDetail {
  final WsWorkspace workspace;
  final List<WsUser> members;
  final List<WsChannel> channels;
  final List<WsLabel> labels;
  final List<WsSprint> sprints;
  final List<WsIntern> assignableInterns;
  final bool canCreateTask;

  const WsWorkspaceDetail({
    required this.workspace,
    required this.members,
    required this.channels,
    required this.labels,
    required this.sprints,
    required this.assignableInterns,
    required this.canCreateTask,
  });

  /// Sprint yang masih bisa diisi tugas (belum selesai).
  List<WsSprint> get openSprints => sprints.where((s) => s.status != 'completed').toList();
}

/// Isian form tugas (buat / ubah). Field null tidak dikirim saat mengubah.
class WsTaskInput {
  final String title;
  final String description;
  final WsPriority priority;
  final List<int> assigneeIds;
  final List<int> labelIds;
  final DateTime? dueAt;
  final int? sprintId;

  /// Item lama membawa id; item yang tidak dikirim dihapus server.
  final List<({int? id, String content, bool isDone})> checklist;

  const WsTaskInput({
    required this.title,
    required this.description,
    required this.priority,
    required this.assigneeIds,
    required this.labelIds,
    required this.dueAt,
    this.sprintId,
    required this.checklist,
  });

  Map<String, dynamic> toJson({required bool creating}) => {
        'title': title.trim(),
        'description': description.trim(),
        'priority': priority.value,
        'assignee_ids': assigneeIds,
        'label_ids': labelIds,
        'due_at': dueAt?.toUtc().toIso8601String(),
        if (creating && sprintId != null) 'sprint_id': sprintId,
        'checklist_items': [
          for (final c in checklist)
            if (c.content.trim().isNotEmpty) {if (c.id != null) 'id': c.id, 'content': c.content.trim(), 'is_done': c.isDone},
        ],
      };
}

/// Hasil satu kali ambil pesan channel.
class WsMessagePage {
  final List<WsMessage> messages;
  final List<WsMessage> updated;
  final bool hasMoreBefore;
  final String? serverTime;
  const WsMessagePage({required this.messages, required this.updated, required this.hasMoreBefore, this.serverTime});
}

/// Endpoint Workspace (`/api/workspace/...`), sama dengan yang dipakai web.
class WorkspaceService {
  final Dio _dio = ApiClient.instance;
  static const _base = ApiConstants.workspace;

  static List<Map<String, dynamic>> _list(dynamic data) =>
      [for (final item in (data as List? ?? const [])) if (item is Map) Map<String, dynamic>.from(item)];

  static Map<String, dynamic> _data(Response response) => Map<String, dynamic>.from(response.data['data'] as Map);

  // ---------------------------------------------------------------------------
  // Kelompok
  // ---------------------------------------------------------------------------

  Future<List<WsWorkspace>> workspaces() async {
    final response = await _dio.get(_base);
    return _list(response.data['data']).map(WsWorkspace.fromJson).toList();
  }

  Future<WsWorkspaceDetail> workspace(int id) async {
    final data = _data(await _dio.get('$_base/$id'));
    return WsWorkspaceDetail(
      workspace: WsWorkspace.fromJson(Map<String, dynamic>.from(data['workspace'] as Map)),
      members: _list(data['members']).map(WsUser.fromJson).whereType<WsUser>().toList(),
      channels: _list(data['channels']).map(WsChannel.fromJson).toList(),
      labels: _list(data['labels']).map(WsLabel.fromJson).toList(),
      sprints: _list(data['sprints']).map(WsSprint.fromJson).toList(),
      assignableInterns: _list(data['assignable_interns']).map(WsIntern.fromJson).toList(),
      canCreateTask: (data['can'] as Map?)?['create_task'] == true,
    );
  }

  /// Anak bimbingan mentor beserta kelompoknya (untuk membuat kelompok / tambah anggota).
  Future<List<WsIntern>> roster() async {
    final response = await _dio.get('$_base/groups/roster');
    return _list(response.data['interns']).map(WsIntern.fromJson).toList();
  }

  Future<WsWorkspace> createGroup({required String name, required String color, String? description, required List<int> internIds}) async {
    final response = await _dio.post('$_base/groups', data: {
      'name': name.trim(),
      'color': color,
      if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
      'intern_ids': internIds,
    });
    return WsWorkspace.fromJson(_data(response));
  }

  /// Ubah nama/warna, atau tandai selesai magang dengan [finish].
  Future<WsWorkspace> updateGroup(int id, {String? name, String? color, bool finish = false}) async {
    final response = await _dio.patch('$_base/groups/$id', data: {
      if (name != null) 'name': name.trim(),
      if (color != null) 'color': color,
      if (finish) 'status': 'finished',
    });
    return WsWorkspace.fromJson(_data(response));
  }

  Future<WsWorkspace> addMembers(int id, List<int> internIds) async {
    final response = await _dio.post('$_base/groups/$id/members', data: {'intern_ids': internIds});
    return WsWorkspace.fromJson(_data(response));
  }

  // ---------------------------------------------------------------------------
  // Tugas
  // ---------------------------------------------------------------------------

  Future<List<WsTask>> tasks(int workspaceId) async {
    final response = await _dio.get('$_base/$workspaceId/tasks');
    return _list(response.data['data']).map(WsTask.fromJson).toList();
  }

  Future<WsTaskDetail> task(int id, {int? viewerUserId}) async {
    return WsTaskDetail.fromJson(_data(await _dio.get('$_base/tasks/$id')), viewerUserId: viewerUserId);
  }

  /// Buat tugas. Dengan [separateCopies] (≥ 2 penanggung jawab) server membuat satu salinan per intern.
  Future<List<WsTask>> createTask(int workspaceId, WsTaskInput input, {bool separateCopies = false}) async {
    final response = await _dio.post('$_base/$workspaceId/tasks', data: {
      ...input.toJson(creating: true),
      if (separateCopies) 'separate_copies': true,
    });
    return _list(response.data['data']).map(WsTask.fromJson).toList();
  }

  Future<void> updateTask(int taskId, WsTaskInput input) async {
    await _dio.put('$_base/tasks/$taskId', data: input.toJson(creating: false));
  }

  Future<void> deleteTask(int taskId) async {
    await _dio.delete('$_base/tasks/$taskId');
  }

  /// Pindah status. Saat intern mengirim ke Review, [note] disimpan sebagai komentar
  /// dan [resultLink] ditambahkan ke tautan hasil.
  Future<void> updateStatus(int taskId, WsStatus status, {String? note, String? resultLink}) async {
    await _dio.patch('$_base/tasks/$taskId/status', data: {
      'status': status.value,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      if (resultLink != null && resultLink.trim().isNotEmpty) 'result_links': [
        {'url': resultLink.trim()},
      ],
    });
  }

  /// Mentor menilai tugas berstatus Review: setujui (boleh dengan nilai) atau minta revisi (wajib catatan).
  Future<void> review(int taskId, {required bool approve, int? score, String? feedback}) async {
    await _dio.patch('$_base/tasks/$taskId/review', data: {
      'decision': approve ? 'approve' : 'revision',
      if (score != null) 'score': score,
      if (feedback != null && feedback.trim().isNotEmpty) 'feedback': feedback.trim(),
    });
  }

  Future<void> setAssignees(int taskId, List<int> internIds) async {
    await _dio.patch('$_base/tasks/$taskId/assignees', data: {'assignee_ids': internIds});
  }

  Future<void> extendDeadline(int taskId, DateTime dueAt, {String? reason}) async {
    await _dio.patch('$_base/tasks/$taskId/deadline', data: {
      'due_at': dueAt.toUtc().toIso8601String(),
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
  }

  Future<void> toggleChecklist(int taskId, int itemId, bool isDone) async {
    await _dio.patch('$_base/tasks/$taskId/checklist/$itemId', data: {'is_done': isDone});
  }

  Future<WsComment> comment(int taskId, String body) async {
    final response = await _dio.post('$_base/tasks/$taskId/comments', data: {'body': body});
    return WsComment.fromJson(_data(response));
  }

  // ---------------------------------------------------------------------------
  // Channel & pesan
  // ---------------------------------------------------------------------------

  /// Tanpa parameter: 50 pesan utama terbaru. [before]: 50 pesan sebelum id itu.
  /// [after] + [since]: polling — pesan baru dan pesan lama yang diedit/dihapus.
  Future<WsMessagePage> messages(int channelId, {int? before, int? after, String? since}) async {
    final response = await _dio.get('$_base/channels/$channelId/messages', queryParameters: {
      if (before != null) 'before': before,
      if (after != null) 'after': after,
      if (since != null) 'since': since,
    });
    final meta = response.data['meta'] is Map ? response.data['meta'] as Map : const {};
    return WsMessagePage(
      messages: _list(response.data['data']).map(WsMessage.fromJson).toList(),
      updated: _list(response.data['updated']).map(WsMessage.fromJson).toList(),
      hasMoreBefore: meta['has_more_before'] == true,
      serverTime: meta['server_time']?.toString(),
    );
  }

  Future<WsMessage> sendMessage(int channelId, String body) async {
    return WsMessage.fromJson(_data(await _dio.post('$_base/channels/$channelId/messages', data: {'body': body})));
  }

  Future<WsMessage> editMessage(int messageId, String body) async {
    return WsMessage.fromJson(_data(await _dio.patch('$_base/messages/$messageId', data: {'body': body})));
  }

  Future<WsMessage> deleteMessage(int messageId) async {
    return WsMessage.fromJson(_data(await _dio.delete('$_base/messages/$messageId')));
  }

  Future<void> markRead(int channelId, int messageId) async {
    await _dio.post('$_base/channels/$channelId/read', data: {'message_id': messageId});
  }

  /// Pesan error dari server (validasi Laravel / 403 Policy) yang siap ditampilkan.
  static String errorMessage(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        final errors = data['errors'];
        if (errors is Map && errors.isNotEmpty) {
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) return first.first.toString();
        }
        final message = data['message']?.toString();
        if (message != null && message.isNotEmpty) return message;
      }
      if (e.response?.statusCode == 403) return 'Anda tidak memiliki akses untuk tindakan ini.';
      if (e.response?.statusCode == 429) return 'Terlalu banyak permintaan. Tunggu sebentar.';
      if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
        return 'Koneksi ke server terlalu lama. Coba lagi.';
      }
      if (e.type == DioExceptionType.connectionError) return 'Tidak dapat terhubung ke server.';
      return 'Terjadi kesalahan (${e.response?.statusCode ?? '-'}).';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }
}
