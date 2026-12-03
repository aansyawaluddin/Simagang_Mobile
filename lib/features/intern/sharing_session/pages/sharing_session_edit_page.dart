import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants.dart';
import '../../../../models/sharing_session.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../providers/sharing_session_provider.dart';

class SharingSessionEditPage extends StatefulWidget {
  final SharingSession session;

  const SharingSessionEditPage({
    super.key,
    required this.session,
  });

  @override
  State<SharingSessionEditPage> createState() => _SharingSessionEditPageState();
}

class _SharingSessionEditPageState extends State<SharingSessionEditPage> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;

  File? _selectedPhoto;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.session.title);
    _descriptionController = TextEditingController(text: widget.session.description);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        _selectedPhoto = File(image.path);
      });
    }
  }

  Future<void> _save() async {
    if (widget.session.isSpeaker && !_formKey.currentState!.validate()) {
      return;
    }

    try {
      final updatedSession = await context.read<SharingSessionProvider>().updateMateri(
        widget.session,
        title: widget.session.isSpeaker ? _titleController.text : null,
        description: widget.session.isSpeaker ? _descriptionController.text : null,
        photo: widget.session.isModerator ? _selectedPhoto : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berhasil menyimpan data')),
        );
        Navigator.pop(context, updatedSession);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan data: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<SharingSessionProvider>().isSaving;
    final session = widget.session;

    Widget? preview;
    if (_selectedPhoto != null) {
      preview = Image.file(_selectedPhoto!, fit: BoxFit.cover);
    } else if (session.documentationPhotoUrl != null) {
      preview = Image.network(
        ApiConstants.secureUrl(session.documentationPhotoUrl!),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            const Center(child: Icon(Icons.broken_image_outlined, size: 36, color: AppColors.outlineVariant)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Sharing Session')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MPageHeader(
                tone: AppTone.sharing,
                icon: Icons.edit_note_rounded,
                title: session.isSpeaker ? 'Lengkapi Materi' : 'Dokumentasi Sesi',
                subtitle: session.title?.isNotEmpty == true ? session.title : 'Sharing Session',
              ),
              const SizedBox(height: 16),
              if (session.isSpeaker) ...[
                MCard(
                  icon: Icons.mic_rounded,
                  tone: AppTone.blue,
                  title: 'Materi Sharing Session',
                  subtitle: 'Diisi oleh pemateri',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const MFieldLabel('Judul Materi'),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(hintText: 'Contoh: Pengenalan Flutter'),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Judul materi tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      const MFieldLabel('Deskripsi Materi'),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          hintText: 'Jelaskan isi materi yang akan dibawakan...',
                          alignLabelWithHint: true,
                        ),
                        maxLines: 5,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Deskripsi materi tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (session.isModerator) ...[
                MCard(
                  icon: Icons.photo_camera_rounded,
                  tone: AppTone.violet,
                  title: 'Dokumentasi',
                  subtitle: 'Unggah foto dokumentasi kegiatan Sharing Session.',
                  child: MUploadBox(
                    onTap: _pickImage,
                    preview: preview,
                    height: 200,
                    icon: Icons.photo_camera_outlined,
                    title: 'Ketuk untuk memilih foto',
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 4),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: isSaving ? null : _save,
                  icon: isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(isSaving ? 'Menyimpan...' : 'Simpan Perubahan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
