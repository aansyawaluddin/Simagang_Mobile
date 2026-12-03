import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../pages/public_chat_page.dart';
import '../providers/public_chat_provider.dart';

/// Tombol melayang Chat Publik (kanan bawah, di atas navbar) dengan lencana jumlah pesan belum dibaca.
/// Selama tombol ini tampil, provider mengecek pesan baru secara berkala.
class PublicChatButton extends StatefulWidget {
  const PublicChatButton({super.key});

  @override
  State<PublicChatButton> createState() => _PublicChatButtonState();
}

class _PublicChatButtonState extends State<PublicChatButton> {
  late final PublicChatProvider _chat;
  bool _watching = false;

  @override
  void initState() {
    super.initState();
    _chat = context.read<PublicChatProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _watching = true;
      _chat.watchBadge();
    });
  }

  @override
  void dispose() {
    if (_watching) _chat.unwatchBadge();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.select<PublicChatProvider, int>((c) => c.unread);
    // Lencana di pojok kanan atas tombol, sedikit keluar dari lingkaran.
    return Badge(
      isLabelVisible: unread > 0,
      label: Text(unread >= 99 ? '99+' : '$unread'),
      backgroundColor: AppColors.error,
      offset: const Offset(-2, 2),
      child: FloatingActionButton(
        heroTag: 'public-chat-fab',
        tooltip: 'Chat Publik',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PublicChatPage())),
        child: const Icon(Icons.forum_rounded),
      ),
    );
  }
}
