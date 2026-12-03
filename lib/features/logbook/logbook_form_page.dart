import 'dart:io';
import '../../core/constants.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../../shared/theme/app_theme.dart';
import '../../core/storage.dart';
import 'package:provider/provider.dart';
import '../auth/auth_provider.dart';
import 'logbook_service.dart';

class LogbookFormPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const LogbookFormPage({super.key, this.initialData});

  @override
  State<LogbookFormPage> createState() => _LogbookFormPageState();
}

class _LogbookFormPageState extends State<LogbookFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _activityController = TextEditingController();
  final _logbookService = LogbookService();

  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  XFile? _photo;
  final ImagePicker _picker = ImagePicker();
  String? _token;

  @override
  void initState() {
    super.initState();
    _loadToken();
    if (widget.initialData != null) {
      _activityController.text = widget.initialData!['activity'] ?? '';
      final dateStr = widget.initialData!['date'];
      if (dateStr != null) {
        _selectedDate = DateTime.tryParse(dateStr) ?? DateTime.now();
      }
    }
  }

  Future<void> _loadToken() async {
    _token = await AppStorage.getToken();
    if (mounted) setState(() {});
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

    setState(() => _isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      String message;
      
      if (widget.initialData != null) {
        final id = widget.initialData!['id'] as int;
        await _logbookService.updateLogbook(
          id,
          dateStr,
          _activityController.text,
          photoPath: _photo?.path,
        );
        message = 'Logbook berhasil diperbarui';
      } else {
        message = await _logbookService.saveLogbook(
          dateStr,
          _activityController.text,
          photoPath: _photo?.path,
        );
      }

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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialData != null ? 'Edit Logbook' : 'Isi Logbook'),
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
              // Date Picker Field
              Text(
                'Tanggal Aktivitas',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _selectDate(context),
                borderRadius: BorderRadius.circular(AppRadius.input),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(color: AppColors.surfaceContainerHigh),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          DateFormat('dd MMMM yyyy').format(_selectedDate),
                          style: textTheme.bodyLarge,
                        ),
                      ),
                      const Icon(
                        Icons.arrow_drop_down,
                        color: AppColors.outline,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Activity Field
              Text(
                'Deskripsi Aktivitas',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _activityController,
                maxLines: 8,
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
              const SizedBox(height: 24),

              // Photo Field
              Text(
                'Bukti Kegiatan (Opsional)',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(AppRadius.input),
                child: Container(
                  width: double.infinity,
                  height: 150,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(color: AppColors.surfaceContainerHigh),
                    image: _photo != null
                        ? DecorationImage(
                            image: FileImage(File(_photo!.path)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _photo == null
                      ? (widget.initialData?['photo_url'] != null && _token != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.input),
                              child: Image.network(
                                ApiConstants.secureUrl(widget.initialData!['photo_url']),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                                headers: {'Authorization': 'Bearer $_token'},
                                errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 40, color: AppColors.outline),
                              ),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image,
                                  color: AppColors.primary,
                                  size: 40,
                                ),
                                SizedBox(height: 8),
                                Text('Upload Gambar Kegiatan'),
                              ],
                            ))
                      : null,
                ),
              ),
              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveLogbook,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : const Text(
                          'Simpan Logbook',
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
