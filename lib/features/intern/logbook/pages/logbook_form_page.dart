import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../../../auth/providers/auth_provider.dart';
import '../providers/logbook_provider.dart';

class LogbookFormPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const LogbookFormPage({super.key, this.initialData});

  @override
  State<LogbookFormPage> createState() => _LogbookFormPageState();
}

class _LogbookFormPageState extends State<LogbookFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _activityController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  XFile? _photo;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _activityController.text = widget.initialData!['activity'] ?? '';
      final dateStr = widget.initialData!['date'];
      if (dateStr != null) {
        _selectedDate = DateTime.tryParse(dateStr) ?? DateTime.now();
      }
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1280,
    );
    if (pickedFile != null) {
      setState(() => _photo = pickedFile);
    }
  }

  @override
  void dispose() {
    _activityController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveLogbook() async {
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

    try {
      final message = await context.read<LogbookProvider>().saveLogbook(
            id: widget.initialData?['id'] as int?,
            date: DateFormat('yyyy-MM-dd').format(_selectedDate),
            activity: _activityController.text,
            photoPath: _photo?.path,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: message.contains('draft')
                ? AppColors.outline
                : AppColors.secondary,
          ),
        );
        Navigator.pop(context, true); // Return true to trigger refresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan logbook: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<LogbookProvider>().isSaving;
    final token = context.watch<AuthProvider>().token;
    final isEdit = widget.initialData != null;

    Widget? preview;
    if (_photo != null) {
      preview = Image.file(File(_photo!.path), fit: BoxFit.cover);
    } else if (widget.initialData?['photo_url'] != null && token != null) {
      preview = Image.network(
        ApiConstants.secureUrl(widget.initialData!['photo_url']),
        fit: BoxFit.cover,
        headers: {'Authorization': 'Bearer $token'},
        errorBuilder: (context, error, stackTrace) =>
            const Center(child: Icon(Icons.broken_image_outlined, size: 36, color: AppColors.outlineVariant)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Logbook' : 'Isi Logbook')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MPageHeader(
                tone: AppTone.logbook,
                icon: isEdit ? Icons.edit_note_rounded : Icons.note_add_rounded,
                title: isEdit ? 'Edit Catatan' : 'Catatan Baru',
                subtitle: 'Ceritakan kegiatan magang Anda secara singkat dan jelas.',
              ),
              const SizedBox(height: 16),
              MCard(
                icon: Icons.assignment_rounded,
                tone: AppTone.logbook,
                title: 'Detail Kegiatan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MFieldLabel('Tanggal Aktivitas'),
                    MPickerBox(
                      icon: Icons.calendar_today_rounded,
                      text: DateFormat('EEEE, dd MMMM yyyy', 'id').format(_selectedDate),
                      onTap: () => _selectDate(context),
                    ),
                    const SizedBox(height: 18),
                    const MFieldLabel('Deskripsi Aktivitas', hint: 'Minimal 10 karakter.'),
                    TextFormField(
                      controller: _activityController,
                      maxLines: 7,
                      decoration: const InputDecoration(
                        hintText: 'Ceritakan apa yang Anda kerjakan hari ini...',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Aktivitas tidak boleh kosong';
                        }
                        if (value.trim().length < 10) {
                          return 'Ceritakan lebih detail (minimal 10 karakter)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    const MFieldLabel('Bukti Kegiatan', optional: true),
                    MUploadBox(
                      onTap: _pickImage,
                      preview: preview,
                      title: 'Upload Gambar Kegiatan',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: isSaving ? null : _saveLogbook,
                  icon: isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(isSaving ? 'Menyimpan...' : 'Simpan Logbook'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
