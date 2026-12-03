import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isSaving = context.watch<MicroSkillProvider>().isSaving;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Tugas Mikro Skill'),
        backgroundColor: AppColors.surfaceContainerLowest,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Judul Tugas / Materi',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (widget.availableTitles != null && widget.availableTitles!.isNotEmpty) ...[
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Pilih Judul'),
                      selected: !_isCustomTitle,
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _isCustomTitle = false;
                            _titleController.text = _selectedDropdownTitle ?? '';
                          });
                        }
                      },
                      selectedColor: AppColors.primary,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: !_isCustomTitle ? Colors.white : AppColors.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Tulis Sendiri'),
                      selected: _isCustomTitle,
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _isCustomTitle = true;
                            _titleController.clear();
                          });
                        }
                      },
                      selectedColor: AppColors.primary,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: _isCustomTitle ? Colors.white : AppColors.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!_isCustomTitle)
                  DropdownButtonFormField<String>(
                    value: _selectedDropdownTitle,
                    hint: const Text('Pilih Judul Tugas'),
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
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
                    validator: (value) {
                      if (value == null) {
                        return 'Silakan pilih judul';
                      }
                      return null;
                    },
                    isExpanded: true,
                  ),
              ],
              if ((widget.availableTitles == null || widget.availableTitles!.isEmpty) || _isCustomTitle)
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
              const SizedBox(height: 24),

              Text(
                'Catatan Tambahan',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Tambahkan keterangan atau link (opsional)...',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Catatan tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              Text(
                'File Bukti Pengerjaan',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickFile,
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _selectedFile == null 
                        ? AppColors.surfaceContainerLow 
                        : AppColors.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(
                      color: _selectedFile == null 
                          ? AppColors.outlineVariant 
                          : AppColors.secondary,
                      style: BorderStyle.solid,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _selectedFile == null ? Icons.upload_file : Icons.check_circle,
                        size: 48,
                        color: _selectedFile == null ? AppColors.outline : AppColors.secondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _selectedFile == null 
                            ? 'Ketuk untuk memilih file' 
                            : 'File Terpilih:',
                        style: TextStyle(
                          color: _selectedFile == null ? AppColors.outline : AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_selectedFile != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _selectedFile!.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.onSurface),
                        ),
                      ] else ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Format didukung: JPG, PNG, PDF',
                          style: TextStyle(fontSize: 12, color: AppColors.outline),
                        ),
                      ]
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 48),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: isSaving ? null : _submitTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : const Text(
                          'Submit Tugas',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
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
