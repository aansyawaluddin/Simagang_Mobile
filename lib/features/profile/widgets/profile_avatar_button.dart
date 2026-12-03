import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../pages/profile_page.dart';

/// Foto profil di kanan AppBar halaman tab. Profil tidak lagi menjadi tab
/// (diganti Workspace), jadi halaman Profil dibuka dari sini.
class ProfileAvatarButton extends StatelessWidget {
  final String fallbackName;
  const ProfileAvatarButton({super.key, this.fallbackName = 'User'});

  static void open(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Tooltip(
        message: 'Profil',
        child: GestureDetector(
          onTap: () => open(context),
          child: CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.heroBorder,
            child: CircleAvatar(radius: 17, backgroundImage: NetworkImage(auth.avatarUrl(fallbackName: fallbackName))),
          ),
        ),
      ),
    );
  }
}
