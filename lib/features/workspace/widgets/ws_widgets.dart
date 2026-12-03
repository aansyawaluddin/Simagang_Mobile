import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../data/workspace_models.dart';

/// Warna khas modul Workspace di aplikasi (menu, header).
const AppTone wsTone = AppTone.violet;

class WsStatusBadge extends StatelessWidget {
  final WsStatus status;
  const WsStatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) => MBadge.tone(status.label, status.tone, icon: status.icon);
}

class WsPriorityBadge extends StatelessWidget {
  final WsPriority priority;
  const WsPriorityBadge(this.priority, {super.key});

  @override
  Widget build(BuildContext context) => MBadge.tone(priority.label, priority.tone, icon: Icons.flag_rounded);
}

/// Avatar bulat: foto bila ada, selain itu inisial.
class WsAvatar extends StatelessWidget {
  final WsUser user;
  final double size;
  const WsAvatar(this.user, {super.key, this.size = 28});

  String get _initials {
    final parts = user.name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts[1][0] : '')).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tone = user.role == 'mentor' ? AppTone.violet : (user.role == 'admin' ? AppTone.rose : AppTone.blue);
    final url = user.avatarUrl;
    return Tooltip(
      message: user.name,
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: tone.bg,
        foregroundImage: url != null && url.isNotEmpty ? NetworkImage(url) : null,
        child: Text(_initials, style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: tone.fg)),
      ),
    );
  }
}

/// Deretan avatar bertumpuk, maksimal [max] lalu "+N".
class WsAvatarStack extends StatelessWidget {
  final List<WsUser> users;
  final double size;
  final int max;
  const WsAvatarStack(this.users, {super.key, this.size = 24, this.max = 3});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const SizedBox.shrink();
    final shown = users.take(max).toList();
    final extra = users.length - shown.length;
    final step = size * 0.7;
    return SizedBox(
      height: size,
      width: step * (shown.length - 1) + size + (extra > 0 ? step + 4 : 0),
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: step * i,
              child: Container(
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                padding: const EdgeInsets.all(1.5),
                child: WsAvatar(shown[i], size: size - 3),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: step * shown.length + 4,
              top: 0,
              bottom: 0,
              child: Center(
                child: Text('+$extra', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.outline)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Teks deadline: merah bila lewat, kuning bila ≤ 3 hari, abu-abu selain itu.
class WsDueText extends StatelessWidget {
  final DateTime? dueAt;
  final bool overdue;
  final bool finished;
  const WsDueText({super.key, required this.dueAt, required this.overdue, this.finished = false});

  static String format(DateTime date) {
    final now = DateTime.now();
    final sameYear = date.year == now.year;
    return DateFormat(sameYear ? 'd MMM, HH:mm' : 'd MMM y, HH:mm', 'id').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final due = dueAt;
    if (due == null) {
      return const Text('Tanpa deadline', style: TextStyle(fontSize: 11.5, color: AppColors.outlineVariant));
    }
    final soon = !finished && !overdue && due.difference(DateTime.now()).inHours <= 72;
    final color = finished
        ? AppColors.outline
        : overdue
            ? AppColors.error
            : soon
                ? AppColors.warning
                : AppColors.outline;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(overdue ? Icons.alarm_off_rounded : Icons.schedule_rounded, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          overdue ? 'Terlambat · ${format(due)}' : format(due),
          style: TextStyle(fontSize: 11.5, fontWeight: overdue || soon ? FontWeight.w700 : FontWeight.w500, color: color),
        ),
      ],
    );
  }
}

/// Ikon kelompok: kotak berwarna dengan inisial nama kelompok.
class WsGroupIcon extends StatelessWidget {
  final WsWorkspace workspace;
  final double size;
  const WsGroupIcon(this.workspace, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final words = workspace.name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty ? '?' : (words.first[0] + (words.length > 1 ? words[1][0] : '')).toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: workspace.color, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Text(initials, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.36)),
    );
  }
}

void wsToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
}
