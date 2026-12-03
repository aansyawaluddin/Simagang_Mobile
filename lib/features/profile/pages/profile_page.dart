import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  // Text Controllers
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _oldPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  // Password Visibility States
  bool _obscureOldPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    
    final auth = context.read<AuthProvider>();
    final user = auth.user ?? {};
    final profileData = auth.profileData ?? const {};

    _nameController = TextEditingController(text: user['name'] ?? '');
    _emailController = TextEditingController(text: user['email'] ?? '');
    _phoneController = TextEditingController(text: profileData['phone']?.toString() ?? '');

    _oldPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 50,
      );

      if (image == null) return;

      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(image.path, filename: image.name),
      });

      await auth.updatePhoto(formData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto profil berhasil diperbarui'), backgroundColor: AppColors.secondary),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui foto: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    try {
      final auth = context.read<AuthProvider>();
      final Map<String, dynamic> data = {
        'name': _nameController.text,
        'email': _emailController.text,
        'phone': _phoneController.text,
      };

      if (_oldPasswordController.text.isNotEmpty && _newPasswordController.text.isNotEmpty) {
        data['old_password'] = _oldPasswordController.text;
        data['new_password'] = _newPasswordController.text;
        data['new_password_confirmation'] = _confirmPasswordController.text;
      }

      await auth.updateProfile(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui'), backgroundColor: AppColors.secondary),
        );
        // Clear password fields
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui profil: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const MIconChip(icon: Icons.logout_rounded, tone: AppTone.rose, size: 48),
        title: const Text('Keluar dari Aplikasi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: const Text('Apakah Anda yakin ingin keluar?', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal', style: TextStyle(color: AppColors.outline)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Tutup dialog
              // Tutup halaman yang mungkin masih terbuka, lalu logout. Halaman
              // utama di main.dart otomatis berganti ke LoginPage, dan setelah
              // login berikutnya kembali ke dashboard. Jangan push LoginPage
              // baru: itu membuang halaman utama sehingga login tidak bisa masuk.
              Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
              await context.read<AuthProvider>().logout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: AppColors.outlineVariant),
          onPressed: onToggle,
        ),
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isSaving = auth.isSaving;
    final isMentor = auth.isMentor;
    // Badge di bawah email: kampus untuk peserta, jabatan untuk mentor.
    final Object? badgeText = isMentor ? (auth.mentorData?['position']) : (auth.internData?['institution']);
    const tone = AppTone.profile;

    return Scaffold(
      appBar: AppBar(
        // Dibuka dari foto profil di AppBar (bukan tab lagi): ada tombol kembali.
        titleSpacing: Navigator.canPop(context) ? 0 : 16,
        title: const BrandTitle(),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            tooltip: 'Keluar',
            onPressed: _confirmLogout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MHero.tone(
              tone,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(color: tone.icon.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6)),
                          ],
                          image: DecorationImage(
                            image: NetworkImage(auth.avatarUrl(fallbackName: 'User')),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Material(
                          color: tone.icon,
                          shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: isSaving ? null : _pickAndUploadImage,
                            child: const Padding(
                              padding: EdgeInsets.all(7),
                              child: Icon(Icons.photo_camera_rounded, size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    auth.user?['name'] ?? (isMentor ? 'Mentor' : 'Peserta'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    auth.user?['email'] ?? '-',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF55637A)),
                  ),
                  if (badgeText != null && badgeText.toString().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    MBadge(
                      text: badgeText.toString(),
                      icon: isMentor ? Icons.badge_rounded : Icons.school_rounded,
                      background: Colors.white,
                      foreground: tone.fg,
                    ),
                  ],
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: isSaving ? null : _pickAndUploadImage,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: const Text('Ganti Foto Profil'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: tone.fg,
                      side: BorderSide(color: tone.line),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isMentor ? 'Unggah foto formal untuk identitas mentor' : 'Unggah foto formal untuk identitas magang',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF55637A)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.badge_outlined,
              tone: tone,
              title: 'Informasi Profil',
              subtitle: 'Data diri yang tampil di SIMAGANG',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MFieldLabel('Nama Lengkap'),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline_rounded, size: 20)),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  const MFieldLabel('Email Institusi / Pribadi'),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.mail_outline_rounded, size: 20)),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Email tidak boleh kosong';
                      }
                      if (!value.contains('@')) {
                        return 'Format email tidak valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  const MFieldLabel('No. Telepon'),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.phone_outlined, size: 20)),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'No. Telepon wajib diisi';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.lock_reset_rounded,
              tone: AppTone.amber,
              title: 'Ubah Kata Sandi',
              subtitle: 'Kosongkan bila tidak ingin mengganti',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _passwordField(
                    controller: _oldPasswordController,
                    hint: 'Kata Sandi Lama',
                    obscure: _obscureOldPassword,
                    onToggle: () => setState(() => _obscureOldPassword = !_obscureOldPassword),
                  ),
                  const SizedBox(height: 12),
                  _passwordField(
                    controller: _newPasswordController,
                    hint: 'Kata Sandi Baru',
                    obscure: _obscureNewPassword,
                    onToggle: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                  ),
                  const SizedBox(height: 12),
                  _passwordField(
                    controller: _confirmPasswordController,
                    hint: 'Konfirmasi Kata Sandi Baru',
                    obscure: _obscureConfirmPassword,
                    onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                    validator: (value) {
                      if (_newPasswordController.text.isNotEmpty && value != _newPasswordController.text) {
                        return 'Kata sandi tidak cocok';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isSaving ? null : _saveProfile,
                icon: isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(isSaving ? 'Menyimpan...' : 'Simpan Perubahan'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Keluar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  backgroundColor: const Color(0xFFFEF2F2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
