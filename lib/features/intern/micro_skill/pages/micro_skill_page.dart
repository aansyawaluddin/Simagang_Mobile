import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../profile/widgets/profile_avatar_button.dart';
import '../../../../core/constants.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../../../auth/providers/auth_provider.dart';
import '../providers/micro_skill_provider.dart';
import 'micro_skill_detail_page.dart';
import 'micro_skill_recommendation_page.dart';

class MicroSkillPage extends StatefulWidget {
  const MicroSkillPage({super.key});

  @override
  State<MicroSkillPage> createState() => _MicroSkillPageState();
}

class _MicroSkillPageState extends State<MicroSkillPage> {
  static const _tone = AppTone.microSkill;

  /// State tampilan saja (buka/tutup panel rekomendasi).
  bool _showRecommendations = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchSkills());
  }

  Future<void> _fetchSkills() async {
    try {
      await context.read<MicroSkillProvider>().fetchSkills();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat tugas: $e')));
      }
    }
  }

  Future<void> _hideRecommendation(String title) async {
    await context.read<MicroSkillProvider>().markRecommendationDone(title);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tugas ditandai selesai')),
      );
    }
  }

  Future<void> _deleteSkill(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tugas'),
        content: const Text('Apakah Anda yakin ingin menghapus tugas ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await context.read<MicroSkillProvider>().deleteSkill(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tugas berhasil dihapus'), backgroundColor: AppColors.secondary),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus tugas: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = context.watch<AuthProvider>().isInternActive;
    final provider = context.watch<MicroSkillProvider>();
    final skills = provider.skills;
    final recommendations = provider.recommendations;
    final paginatedSkills = provider.paginatedSkills;
    final approved = skills.where((e) => e['status'] == 'approved').length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: Navigator.canPop(context) ? 0 : 16,
        title: const BrandTitle(),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.outline),
            onPressed: _fetchSkills,
            tooltip: 'Muat ulang',
          ),
          const SizedBox(width: 4),
          const ProfileAvatarButton(fallbackName: 'Peserta'),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchSkills,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MPageHeader(
              tone: _tone,
              icon: Icons.workspace_premium_rounded,
              title: 'Mikro Skill',
              subtitle: 'Kerjakan materi rekomendasi lalu kumpulkan bukti tugasnya.',
              bottom: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: _tone.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'TUGAS DINILAI',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.9,
                                  color: _tone.fg,
                                ),
                              ),
                            ),
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(text: '$approved'),
                                TextSpan(
                                  text: '/${skills.length}',
                                  style: const TextStyle(fontSize: 13, color: AppColors.outline),
                                ),
                              ]),
                              style: monoStyle(fontSize: 18),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        MProgressBar(
                          value: skills.isEmpty ? 0 : approved / skills.length,
                          color: _tone.icon,
                          trackColor: AppColors.track,
                        ),
                      ],
                    ),
                  ),
                  if (isActive) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      // Daftar dimuat ulang oleh MicroSkillProvider setelah simpan.
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MicroSkillDetailPage(availableTitles: provider.availableTitles),
                        ),
                      ),
                      icon: const Icon(Icons.upload_rounded),
                      label: const Text('Kumpul Tugas'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEA580C)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (provider.isLoading || !provider.hasLoaded)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (recommendations.isNotEmpty) ...[
                _buildRecommendationSection(recommendations),
                const SizedBox(height: 16),
              ],
              MCard(
                icon: Icons.task_alt_rounded,
                tone: _tone,
                title: 'Tugas Saya',
                subtitle: '${skills.length} tugas dikumpulkan',
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (skills.isEmpty)
                      const MEmpty(
                        icon: Icons.workspace_premium_outlined,
                        title: 'Belum ada tugas Mikro Skill',
                        subtitle: 'Materi/tugas yang sudah dikerjakan akan tampil di sini.',
                      )
                    else ...[
                      for (var i = 0; i < paginatedSkills.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildSkillCard(paginatedSkills[i]),
                      ],
                      const SizedBox(height: 14),
                      MPagination(
                        currentPage: provider.currentPage,
                        lastPage: provider.lastPage,
                        onPageChanged: provider.goToPage,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationSection(List<dynamic> recommendations) {
    return MCard(
      icon: Icons.lightbulb_rounded,
      tone: AppTone.amber,
      title: 'Rekomendasi Tugas',
      subtitle: '${recommendations.length} materi belum dikerjakan',
      trailing: IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: _showRecommendations ? 'Sembunyikan' : 'Tampilkan',
        onPressed: () => setState(() => _showRecommendations = !_showRecommendations),
        icon: Icon(
          _showRecommendations ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
          color: AppColors.outline,
        ),
      ),
      padding: _showRecommendations ? const EdgeInsets.fromLTRB(0, 12, 0, 14) : const EdgeInsets.only(bottom: 14),
      child: !_showRecommendations
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final rec in recommendations)
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: _buildRecommendationCard(rec),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TextButton.icon(
                      // Tanda selesai di halaman itu langsung tersimpan di MicroSkillProvider.
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MicroSkillRecommendationPage()),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: const Text('Lihat Semua'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _openLink(dynamic link) async {
    if (link != null && link.toString().isNotEmpty) {
      final uri = Uri.parse(link.toString());
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka link tersebut')),
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link tidak tersedia')));
    }
  }

  Widget _buildRecommendationCard(Map<String, dynamic> item) {
    final title = item['judul_micro'] ?? 'Tugas Mikro Skill';
    final desc = item['deskripsi'] ?? 'Rekomendasi untuk dikerjakan';

    return Container(
      width: 240,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.row,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.rowBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MIconChip(icon: Icons.school_rounded, tone: _tone, size: 34),
              const Spacer(),
              Tooltip(
                message: 'Tandai selesai',
                child: InkWell(
                  onTap: () => _hideRecommendation(title),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Icon(Icons.check_rounded, size: 16, color: AppColors.secondary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.outline, height: 1.4),
          ),
          const SizedBox(height: 12),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openLink(item['link_micro']),
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: const Text('Buka Materi'),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillCard(Map<String, dynamic> item) {
    final auth = context.watch<AuthProvider>();
    final token = auth.token;
    final title = item['title'] ?? 'Tugas Mikro Skill';
    final status = item['status'] ?? 'pending';
    final id = item['id'] as int;
    final photoUrl = item['photo_url'] ?? item['bukti_tugas'] ?? item['file_url'];

    final MBadge badge;
    switch (status) {
      case 'approved':
        badge = MBadge.tone('Selesai & Dinilai', AppTone.green, icon: Icons.check_circle_rounded);
        break;
      case 'rejected':
        badge = MBadge.tone('Perlu Perbaikan', AppTone.rose, icon: Icons.error_rounded);
        break;
      default:
        badge = MBadge.tone('Menunggu Penilaian', AppTone.amber, icon: Icons.hourglass_top_rounded);
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.row,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.rowBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 2, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 6),
                      badge,
                    ],
                  ),
                ),
                if (auth.isInternActive)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.outline),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (value) {
                      if (value == 'edit') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MicroSkillDetailPage(
                              existingSubmission: item,
                              availableTitles: context.read<MicroSkillProvider>().availableTitles,
                            ),
                          ),
                        );
                      } else if (value == 'delete') {
                        _deleteSkill(id);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_rounded, size: 18, color: AppColors.primary),
                            SizedBox(width: 10),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_rounded, size: 18, color: AppColors.error),
                            SizedBox(width: 10),
                            Text('Hapus', style: TextStyle(color: AppColors.error)),
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  const SizedBox(width: 10),
              ],
            ),
          ),
          if (photoUrl != null && token != null)
            Image.network(
              ApiConstants.secureUrl(photoUrl.toString()),
              height: 170,
              fit: BoxFit.cover,
              headers: {'Authorization': 'Bearer $token'},
              errorBuilder: (context, error, stackTrace) => Container(
                height: 110,
                color: AppColors.surfaceContainer,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image_outlined, size: 32, color: AppColors.outlineVariant),
                    SizedBox(height: 4),
                    Text(
                      'Gambar bukti tugas tidak dapat dimuat',
                      style: TextStyle(fontSize: 12, color: AppColors.outline),
                    ),
                  ],
                ),
              ),
            ),
          if (item['description'] != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Text(
                item['description'],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: AppColors.outline, height: 1.45),
              ),
            ),
        ],
      ),
    );
  }
}
