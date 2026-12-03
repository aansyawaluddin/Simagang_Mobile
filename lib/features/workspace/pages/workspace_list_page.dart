import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/widgets/profile_avatar_button.dart';
import '../data/workspace_models.dart';
import '../providers/workspace_list_provider.dart';
import '../widgets/ws_widgets.dart';
import 'group_form_page.dart';
import 'workspace_detail_page.dart';

/// Tab Workspace: daftar kelompok (Space pribadi intern dan Workspace Tim).
class WorkspaceListPage extends StatefulWidget {
  const WorkspaceListPage({super.key});

  @override
  State<WorkspaceListPage> createState() => _WorkspaceListPageState();
}

class _WorkspaceListPageState extends State<WorkspaceListPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<WorkspaceListProvider>();
      if (!provider.hasLoaded) provider.fetch();
    });
  }

  Future<void> _open(WsWorkspace workspace) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => WorkspaceDetailPage(workspace: workspace)));
    // Status tugas atau pesan bisa berubah di dalam: segarkan angka di kartu.
    if (mounted) context.read<WorkspaceListProvider>().fetch();
  }

  Future<void> _createGroup() async {
    final created = await Navigator.push<WsWorkspace>(context, MaterialPageRoute(builder: (_) => const GroupFormPage()));
    if (created == null || !mounted) return;
    wsToast(context, 'Kelompok ${created.name} dibuat.');
    context.read<WorkspaceListProvider>().fetch();
    _open(created);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WorkspaceListProvider>();
    final isMentor = context.watch<AuthProvider>().isMentor;
    final active = provider.active;
    final finished = provider.finished;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: const BrandTitle(),
        actions: [ProfileAvatarButton(fallbackName: isMentor ? 'Mentor' : 'Peserta')],
      ),
      body: RefreshIndicator(
        onRefresh: provider.fetch,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            MPageHeader(
              tone: wsTone,
              icon: Icons.workspaces_rounded,
              title: 'Workspace',
              subtitle: isMentor
                  ? 'Kelompok bimbingan, tugas, dan progresnya.'
                  : 'Tugas dari mentor dan kelompok tempat Anda bekerja.',
              trailing: provider.hasLoaded ? MBadge.tone('${active.length} aktif', wsTone) : null,
            ),
            if (isMentor) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _createGroup,
                icon: const Icon(Icons.group_add_rounded),
                label: const Text('Buat kelompok baru'),
              ),
            ],
            const SizedBox(height: 16),
            if (provider.isLoading && !provider.hasLoaded)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (provider.error != null && provider.items.isEmpty)
              MEmpty(
                icon: Icons.cloud_off_rounded,
                title: 'Workspace belum bisa dimuat',
                subtitle: provider.error,
                action: FilledButton(onPressed: provider.fetch, child: const Text('Coba lagi')),
              )
            else if (provider.items.isEmpty)
              MEmpty(
                icon: Icons.workspaces_outline,
                title: 'Belum ada kelompok',
                subtitle: isMentor
                    ? 'Buat kelompok untuk anak bimbingan Anda dengan tombol di atas.'
                    : 'Anda belum dimasukkan ke kelompok. Hubungi mentor Anda.',
              )
            else ...[
              for (final w in active) ...[_WorkspaceCard(workspace: w, onTap: () => _open(w)), const SizedBox(height: 12)],
              if (finished.isNotEmpty) ...[
                const SizedBox(height: 8),
                const MLabel('Selesai'),
                const SizedBox(height: 10),
                for (final w in finished) ...[_WorkspaceCard(workspace: w, onTap: () => _open(w)), const SizedBox(height: 12)],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  final WsWorkspace workspace;
  final VoidCallback onTap;
  const _WorkspaceCard({required this.workspace, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = workspace;
    final total = w.totalTasks;
    final done = w.stats[WsStatus.done] ?? 0;
    return Material(
      color: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: w.isArchived ? 0.7 : 1,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    WsGroupIcon(w),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.onSurface),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [if (w.teamName != null) w.teamName!, '${w.membersCount} anggota'].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.outline),
                          ),
                        ],
                      ),
                    ),
                    if (w.unreadMessages > 0)
                      Badge(
                        label: Text(w.unreadMessages > 99 ? '99+' : '${w.unreadMessages}'),
                        backgroundColor: AppColors.error,
                        child: const Icon(Icons.chat_bubble_outline_rounded, size: 20, color: AppColors.outline),
                      ),
                    if (w.isArchived) MBadge.tone('Selesai', AppTone.slate),
                  ],
                ),
                const SizedBox(height: 12),
                MProgressBar(value: total == 0 ? 0 : done / total, color: w.color),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in WsStatus.values)
                      if ((w.stats[s] ?? 0) > 0) MBadge.tone('${s.label} ${w.stats[s]}', s.tone),
                    if (w.late > 0) MBadge.tone('Terlambat ${w.late}', AppTone.rose, icon: Icons.alarm_off_rounded),
                    if (total == 0) MBadge.tone('Belum ada tugas', AppTone.slate),
                  ],
                ),
                if (w.nextDeadlineAt != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.flag_outlined, size: 14, color: AppColors.outline),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Berikutnya: ${w.nextDeadlineTitle ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.onSurface),
                        ),
                      ),
                      const SizedBox(width: 8),
                      WsDueText(dueAt: w.nextDeadlineAt, overdue: false),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
