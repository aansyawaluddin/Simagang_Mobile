import 'package:flutter/material.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../data/workspace_models.dart';
import '../data/workspace_service.dart';
import '../widgets/ws_widgets.dart';

/// Form kelompok untuk mentor: buat kelompok baru dari anak bimbingan yang belum
/// berkelompok, atau ubah nama/warna kelompok yang ada. Mengembalikan kelompok
/// yang tersimpan, atau null bila dibatalkan.
class GroupFormPage extends StatefulWidget {
  final WsWorkspace? group;
  const GroupFormPage({super.key, this.group});

  @override
  State<GroupFormPage> createState() => _GroupFormPageState();
}

class _GroupFormPageState extends State<GroupFormPage> {
  final _form = GlobalKey<FormState>();
  final _service = WorkspaceService();
  late final TextEditingController _name = TextEditingController(text: widget.group?.name ?? '');
  final _description = TextEditingController();
  late String _color = widget.group != null ? wsColorHex(widget.group!.color) : wsGroupColors.first;

  List<WsIntern>? _roster;
  String? _rosterError;
  final Set<int> _selected = {};
  bool _saving = false;

  bool get _editing => widget.group != null;

  @override
  void initState() {
    super.initState();
    if (!_editing) _loadRoster();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadRoster() async {
    try {
      final roster = await _service.roster();
      if (mounted) setState(() => _roster = roster);
    } catch (e) {
      if (mounted) setState(() => _rosterError = WorkspaceService.errorMessage(e));
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    if (!_editing && _selected.isEmpty) {
      wsToast(context, 'Pilih minimal satu anak bimbingan.');
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = _editing
          ? await _service.updateGroup(widget.group!.id, name: _name.text, color: _color)
          : await _service.createGroup(name: _name.text, color: _color, description: _description.text, internIds: _selected.toList());
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) wsToast(context, WorkspaceService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Text(_editing ? 'Ubah Kelompok' : 'Kelompok Baru')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const MFieldLabel('Nama kelompok'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _name,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Mis. Tim Redesign Website', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Nama kelompok wajib diisi.' : null,
            ),
            const SizedBox(height: 14),
            const MFieldLabel('Warna'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final hex in wsGroupColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = hex),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: wsHexColor(hex),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: _color == hex ? AppColors.onSurface : Colors.transparent, width: 2.5),
                      ),
                      child: _color == hex ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
                    ),
                  ),
              ],
            ),
            if (!_editing) ...[
              const SizedBox(height: 14),
              const MFieldLabel('Deskripsi', optional: true),
              const SizedBox(height: 6),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Fokus pekerjaan kelompok ini.', counterText: ''),
              ),
              const SizedBox(height: 14),
              MFieldLabel('Anggota', hint: '${_selected.length} dipilih'),
              const SizedBox(height: 6),
              InternPicker(roster: _roster, error: _rosterError, selected: _selected, onChanged: () => setState(() {})),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded),
              label: Text(_editing ? 'Simpan' : 'Buat kelompok'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Daftar centang anak bimbingan. Yang sudah berkelompok tampil tapi tidak bisa dipilih.
class InternPicker extends StatelessWidget {
  final List<WsIntern>? roster;
  final String? error;
  final Set<int> selected;
  final VoidCallback onChanged;
  const InternPicker({super.key, required this.roster, this.error, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    if (error != null) return Text(error!, style: const TextStyle(color: AppColors.error));
    final list = roster;
    if (list == null) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
    if (list.isEmpty) {
      return const Text('Belum ada anak bimbingan.', style: TextStyle(color: AppColors.outline));
    }
    final sorted = [...list]..sort((a, b) => (a.groupName == null ? 0 : 1).compareTo(b.groupName == null ? 0 : 1));
    return MCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final i in sorted)
            CheckboxListTile(
              value: selected.contains(i.id),
              onChanged: i.groupName != null
                  ? null
                  : (v) {
                      v == true ? selected.add(i.id) : selected.remove(i.id);
                      onChanged();
                    },
              secondary: WsAvatar(i.asUser, size: 34),
              title: Text(i.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: i.groupName != null
                  ? Text('Sudah di ${i.groupName}', style: const TextStyle(fontSize: 12))
                  : const Text('Belum berkelompok', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
            ),
        ],
      ),
    );
  }
}

/// Tambah anak bimbingan yang belum berkelompok ke [group]. Mengembalikan true bila tersimpan.
Future<bool> showAddMembersSheet(BuildContext context, WsWorkspace group) async {
  final service = WorkspaceService();
  final selected = <int>{};
  List<WsIntern>? roster;
  String? error;
  var saving = false;
  var started = false;

  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheet) {
        if (!started) {
          started = true;
          service.roster().then((r) => setSheet(() => roster = r)).catchError((Object e) => setSheet(() => error = WorkspaceService.errorMessage(e)));
        }
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text('Tambah anggota ${group.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Hanya anak bimbingan yang belum berkelompok yang bisa ditambahkan.', style: TextStyle(fontSize: 12.5, color: AppColors.outline)),
              const SizedBox(height: 12),
              InternPicker(roster: roster, error: error, selected: selected, onChanged: () => setSheet(() {})),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: saving || selected.isEmpty
                    ? null
                    : () async {
                        setSheet(() => saving = true);
                        try {
                          await service.addMembers(group.id, selected.toList());
                          if (context.mounted) Navigator.pop(context, true);
                        } catch (e) {
                          if (context.mounted) wsToast(context, WorkspaceService.errorMessage(e));
                          setSheet(() => saving = false);
                        }
                      },
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(selected.isEmpty ? 'Pilih anggota' : 'Tambahkan ${selected.length} orang'),
              ),
            ],
          ),
        );
      },
    ),
  );
  return ok == true;
}
