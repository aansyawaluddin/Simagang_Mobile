import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/workspace_models.dart';
import '../data/workspace_service.dart';
import '../widgets/ws_widgets.dart';

/// Form buat / ubah tugas. Mengembalikan `true` bila tersimpan.
class TaskFormPage extends StatefulWidget {
  final int workspaceId;
  final WsWorkspaceDetail workspace;

  /// Diisi saat mengubah tugas yang sudah ada.
  final WsTaskDetail? task;

  const TaskFormPage({super.key, required this.workspaceId, required this.workspace, this.task});

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _ChecklistRow {
  final int? id;
  final TextEditingController text;
  bool isDone;
  _ChecklistRow({this.id, String content = '', this.isDone = false}) : text = TextEditingController(text: content);
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _form = GlobalKey<FormState>();
  final _service = WorkspaceService();
  late final TextEditingController _title;
  late final TextEditingController _description;

  late WsPriority _priority;
  late Set<int> _assignees;
  late Set<int> _labels;
  DateTime? _dueAt;
  int? _sprintId;
  bool _separateCopies = false;
  final List<_ChecklistRow> _checklist = [];
  bool _saving = false;

  bool get _editing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.card.title ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _priority = t?.card.priority ?? WsPriority.medium;
    _assignees = {...?t?.card.assigneeInternIds};
    _labels = {...?t?.card.labels.map((l) => l.id)};
    _dueAt = t?.card.dueAt;
    _sprintId = t?.sprintId ?? _defaultSprint();
    // Intern (ketua sprint) tidak bisa memakai Backlog: pilih sprint pertama yang terbuka.
    final open = widget.workspace.openSprints;
    if (t == null && _sprintId == null && open.isNotEmpty && !context.read<AuthProvider>().isMentor) {
      _sprintId = open.first.id;
    }
    for (final item in t?.checklist ?? const <WsChecklistItem>[]) {
      _checklist.add(_ChecklistRow(id: item.id, content: item.content, isDone: item.isDone));
    }
    // Intern hanya bisa menugaskan dirinya sendiri: pilih otomatis bila cuma satu pilihan.
    if (t == null && widget.workspace.assignableInterns.length == 1) {
      _assignees = {widget.workspace.assignableInterns.first.id};
    }
  }

  /// Tugas baru masuk sprint aktif bila ada (sama dengan `defaultSprintId` di web), selain itu Backlog.
  int? _defaultSprint() {
    final open = widget.workspace.openSprints;
    for (final s in open) {
      if (s.status == 'active') return s.id;
    }
    return null;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    for (final c in _checklist) {
      c.text.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final initial = _dueAt ?? DateTime(now.year, now.month, now.day + 7, 17);
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (!mounted) return;
    final t = time ?? const TimeOfDay(hour: 17, minute: 0);
    setState(() => _dueAt = DateTime(date.year, date.month, date.day, t.hour, t.minute));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final input = WsTaskInput(
      title: _title.text,
      description: _description.text,
      priority: _priority,
      assigneeIds: _assignees.toList(),
      labelIds: _labels.toList(),
      dueAt: _dueAt,
      sprintId: _sprintId,
      checklist: [for (final c in _checklist) (id: c.id, content: c.text.text, isDone: c.isDone)],
    );
    try {
      if (_editing) {
        await _service.updateTask(widget.task!.card.id, input);
      } else {
        final created = await _service.createTask(widget.workspaceId, input, separateCopies: _separateCopies && _assignees.length > 1);
        if (mounted && created.length > 1) wsToast(context, '${created.length} tugas dibuat, satu per intern.');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workspace;
    final isIntern = !context.watch<AuthProvider>().isMentor;
    final sprints = w.openSprints;

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Text(_editing ? 'Ubah ${widget.task!.card.code}' : 'Tugas Baru')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const MFieldLabel('Judul'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _title,
              maxLength: 150,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Mis. Integrasi API absensi', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Judul wajib diisi.' : null,
            ),
            const SizedBox(height: 14),
            const MFieldLabel('Deskripsi', optional: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 8,
              maxLength: 10000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Tujuan, langkah, dan hasil yang diharapkan.', counterText: ''),
            ),
            const SizedBox(height: 14),
            const MFieldLabel('Prioritas'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in WsPriority.values)
                  _Choice(label: p.label, tone: p.tone, selected: _priority == p, onTap: () => setState(() => _priority = p)),
              ],
            ),
            const SizedBox(height: 16),
            const MFieldLabel('Deadline', optional: true, hint: 'Wajib di Space pribadi'),
            const SizedBox(height: 6),
            MPickerBox(
              icon: Icons.event_rounded,
              text: _dueAt == null ? 'Pilih tanggal & jam' : WsDueText.format(_dueAt!),
              onTap: _pickDue,
            ),
            if (_dueAt != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => setState(() => _dueAt = null), child: const Text('Kosongkan deadline')),
              ),
            if (!_editing && sprints.isNotEmpty) ...[
              const SizedBox(height: 14),
              MFieldLabel('Sprint', optional: !isIntern),
              const SizedBox(height: 6),
              DropdownButtonFormField<int?>(
                initialValue: _sprintId,
                items: [
                  if (!isIntern) const DropdownMenuItem<int?>(value: null, child: Text('Backlog')),
                  for (final s in sprints)
                    DropdownMenuItem<int?>(value: s.id, child: Text('${s.name}${s.status == 'active' ? ' (berjalan)' : ''}')),
                ],
                onChanged: (v) => setState(() => _sprintId = v),
              ),
            ],
            if (w.assignableInterns.isNotEmpty) ...[
              const SizedBox(height: 16),
              const MFieldLabel('Penanggung jawab', optional: true),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final i in w.assignableInterns)
                    FilterChip(
                      avatar: WsAvatar(i.asUser, size: 22),
                      label: Text(i.name),
                      selected: _assignees.contains(i.id),
                      onSelected: (v) => setState(() => v ? _assignees.add(i.id) : _assignees.remove(i.id)),
                      showCheckmark: false,
                      selectedColor: AppTone.blue.bg,
                      side: BorderSide(color: _assignees.contains(i.id) ? AppTone.blue.icon : AppColors.cardBorder),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _assignees.contains(i.id) ? AppTone.blue.fg : AppColors.onSurface,
                      ),
                    ),
                ],
              ),
              if (!_editing && _assignees.length > 1)
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Buat salinan terpisah per intern', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Setiap intern mendapat tugasnya sendiri.', style: TextStyle(fontSize: 12)),
                  value: _separateCopies,
                  onChanged: (v) => setState(() => _separateCopies = v),
                ),
            ],
            if (w.labels.isNotEmpty) ...[
              const SizedBox(height: 16),
              const MFieldLabel('Label', optional: true),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in w.labels)
                    FilterChip(
                      label: Text(l.name),
                      selected: _labels.contains(l.id),
                      onSelected: (v) => setState(() => v ? _labels.add(l.id) : _labels.remove(l.id)),
                      showCheckmark: false,
                      selectedColor: l.color.withValues(alpha: 0.16),
                      side: BorderSide(color: _labels.contains(l.id) ? l.color : AppColors.cardBorder),
                      labelStyle: TextStyle(fontWeight: FontWeight.w700, color: _labels.contains(l.id) ? l.color : AppColors.outline),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            const MFieldLabel('Checklist', optional: true),
            const SizedBox(height: 6),
            for (var i = 0; i < _checklist.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Checkbox(value: _checklist[i].isDone, onChanged: (v) => setState(() => _checklist[i].isDone = v ?? false)),
                    Expanded(
                      child: TextField(
                        controller: _checklist[i].text,
                        maxLength: 255,
                        decoration: InputDecoration(hintText: 'Langkah ${i + 1}', isDense: true, counterText: ''),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus langkah',
                      icon: const Icon(Icons.close_rounded, color: AppColors.outline),
                      onPressed: () => setState(() => _checklist.removeAt(i).text.dispose()),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _checklist.length >= 50 ? null : () => setState(() => _checklist.add(_ChecklistRow())),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah langkah'),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded),
              label: Text(_editing ? 'Simpan perubahan' : 'Buat tugas'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pilihan tunggal bergaya chip berwarna (dipakai pilihan prioritas & warna).
class _Choice extends StatelessWidget {
  final String label;
  final AppTone tone;
  final bool selected;
  final VoidCallback onTap;
  const _Choice({required this.label, required this.tone, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? tone.bg : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: selected ? tone.icon : AppColors.cardBorder, width: selected ? 1.5 : 1)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? tone.fg : AppColors.outline),
          ),
        ),
      ),
    );
  }
}
