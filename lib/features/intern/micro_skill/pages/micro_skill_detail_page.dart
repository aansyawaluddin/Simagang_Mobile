import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../../../auth/providers/auth_provider.dart';
import '../data/micro_skill_service.dart';
import '../providers/micro_skill_provider.dart';

class MicroSkillDetailPage extends StatefulWidget {
  final String? suggestedTitle;
  final Map<String, dynamic>? existingSubmission;
  final List<String>? availableTitles;

  const MicroSkillDetailPage({super.key, this.suggestedTitle, this.existingSubmission, this.availableTitles});

  @override
  State<MicroSkillDetailPage> createState() => _MicroSkillDetailPageState();
}

class _MicroSkillDetailPageState extends State<MicroSkillDetailPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  PlatformFile? _selectedFile;

  String? _selectedDropdownTitle;
  bool _isCustomTitle = false;

  @override
  void initState() {
    super.initState();
    String? initialTitle;
    if (widget.suggestedTitle != null) {
      initialTitle = widget.suggestedTitle;
    } else if (widget.existingSubmission != null) {
      initialTitle = widget.existingSubmission!['title'];
      _descController.text = widget.existingSubmission!['description'] ?? '';
    }

    if (initialTitle != null && initialTitle.isNotEmpty) {
      _titleController.text = initialTitle;
      if (widget.availableTitles != null && widget.availableTitles!.contains(initialTitle)) {
        _selectedDropdownTitle = initialTitle;
        _isCustomTitle = false;
      } else if (widget.availableTitles != null && widget.availableTitles!.isNotEmpty) {
        _isCustomTitle = true;
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await MicroSkillService.pickEvidenceFile();
    if (file != null) {
      setState(() {
        _selectedFile = file;
      });
    }
  }

  Future<void> _submitTask() async {
    if (!context.read<AuthProvider>().isInternActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda sudah tidak aktif sebagai peserta magang.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFile == null && widget.existingSubmission == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda harus mengunggah file bukti pengerjaan'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    try {
      await context.read<MicroSkillProvider>().saveSkill(
            id: widget.existingSubmission?['id'] as int?,
            title: _titleController.text,
            description: _descController.text,
            evidence: _selectedFile,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.existingSubmission != null ? 'Tugas berhasil diperbarui!' : 'Tugas berhasil diunggah!'),
            backgroundColor: AppColors.secondary,
          ),
        );
        Navigator.pop(context, true); // Return true to refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan tugas: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _titleModeChip(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: selected
                ? const [BoxShadow(color: Color(0x140F172A), blurRadius: 6, offset: Offset(0, 2))]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.primary : AppColors.outline,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<MicroSkillProvider>().isSaving;
    final isEdit = widget.existingSubmission != null;
    final hasTitles = widget.availableTitles != null && widget.availableTitles!.isNotEmpty;
    const tone = AppTone.microSkill;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Tugas Mikro Skill' : 'Upload Tugas Mikro Skill')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MPageHeader(
                tone: tone,
                icon: Icons.upload_file_rounded,
                title: isEdit ? 'Perbarui Tugas' : 'Kumpulkan Tugas',
                subtitle: 'Unggah bukti pengerjaan materi mikro skill Anda.',
              ),
              const SizedBox(height: 16),
              MCard(
                icon: Icons.assignment_rounded,
                tone: tone,
                title: 'Detail Tugas',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MFieldLabel('Judul Tugas / Materi'),
                    if (hasTitles) ...[
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            _titleModeChip('Pilih Judul', !_isCustomTitle, () {
                              setState(() {
                                _isCustomTitle = false;
                                _titleController.text = _selectedDropdownTitle ?? '';
                              });
                            }),
                            _titleModeChip('Tulis Sendiri', _isCustomTitle, () {
                              setState(() {
                                _isCustomTitle = true;
                                _titleController.clear();
                              });
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (!_isCustomTitle)
                        DropdownButtonFormField<String>(
                          initialValue: _selectedDropdownTitle,
                          hint: const Text('Pilih Judul Tugas'),
                          borderRadius: BorderRadius.circular(12),
                          items: widget.availableTitles!.toSet().map((title) {
                            return DropdownMenuItem(
                              value: title,
                              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedDropdownTitle = val;
                              _titleController.text = val ?? '';
                            });
                          },
                          validator: (value) => value == null ? 'Silakan pilih judul' : null,
                          isExpanded: true,
                        ),
                    ],
                    if (!hasTitles || _isCustomTitle)
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          hintText: _isCustomTitle ? 'Ketik judul kustom di sini...' : 'Contoh: Modul 1 - UI/UX Design',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Judul tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                    const SizedBox(height: 18),
                    const MFieldLabel('Catatan Tambahan'),
                    TextFormField(
                      controller: _descController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Tambahkan keterangan atau link...',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Catatan tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    MFieldLabel(
                      'File Bukti Pengerjaan',
                      hint: isEdit ? 'Kosongkan bila tidak ingin mengganti file.' : 'Format didukung: JPG, PNG, PDF',
                    ),
                    _selectedFile == null
                        ? MUploadBox(
                            onTap: _pickFile,
                            height: 140,
                            icon: Icons.upload_file_rounded,
                            title: 'Ketuk untuk memilih file',
                            subtitle: 'JPG, PNG, atau PDF',
                          )
                        : Material(
                            color: AppTone.green.bg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                              side: BorderSide(color: AppTone.green.line),
                            ),
                            child: InkWell(
                              onTap: _pickFile,
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    const MIconChip(icon: Icons.description_rounded, tone: AppTone.green, size: 40, filled: true),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selectedFile!.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                                          ),
                                          Text(
                                            'File terpilih • ketuk untuk mengganti',
                                            style: TextStyle(fontSize: 11.5, color: AppTone.green.fg),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.check_circle_rounded, color: AppTone.green.icon),
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: isSaving ? null : _submitTask,
                  icon: isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(isSaving ? 'Mengirim...' : 'Submit Tugas'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
