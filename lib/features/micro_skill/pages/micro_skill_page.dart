import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants.dart';
import '../../../shared/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/micro_skill_provider.dart';
import 'micro_skill_detail_page.dart';
import 'micro_skill_recommendation_page.dart';

class MicroSkillPage extends StatefulWidget {
  const MicroSkillPage({super.key});

  @override
  State<MicroSkillPage> createState() => _MicroSkillPageState();
}

class _MicroSkillPageState extends State<MicroSkillPage> {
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
    final lastPage = provider.lastPage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mikro Skill'),
        backgroundColor: AppColors.surfaceContainerLowest,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchSkills),
        ],
      ),
      body: provider.isLoading || !provider.hasLoaded
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchSkills,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (recommendations.isNotEmpty) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() =>
                                        _showRecommendations =
                                            !_showRecommendations),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'Rekomendasi Tugas',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                    fontWeight:
                                                        FontWeight.bold),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          _showRecommendations
                                              ? Icons.keyboard_arrow_up_rounded
                                              : Icons
                                                  .keyboard_arrow_down_rounded,
                                          color: AppColors.primary,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: () => setState(() =>
                                          _showRecommendations =
                                              !_showRecommendations),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 4),
                                        child: Text(
                                          _showRecommendations
                                              ? 'Sembunyikan'
                                              : 'Tampilkan',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_showRecommendations) ...[
                                      const SizedBox(width: 6),
                                      InkWell(
                                        // Tanda selesai di halaman itu langsung
                                        // tersimpan di MicroSkillProvider.
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const MicroSkillRecommendationPage(),
                                            ),
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 4),
                                          child: Text(
                                            'Lihat Semua',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            if (_showRecommendations) ...[
                              const SizedBox(height: 12),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: recommendations
                                        .map((rec) => Padding(
                                              padding: const EdgeInsets.only(
                                                  right: 12.0),
                                              child:
                                                  _buildRecommendationCard(rec),
                                            ))
                                        .toList(),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                          ],
                          Text(
                            'Tugas Saya',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          if (skills.isEmpty)
                            _buildEmptyState()
                          else
                            ...paginatedSkills.map((skill) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _buildSkillCard(skill),
                                )),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: (skills.isNotEmpty || isActive)
          ? Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
                border: Border(
                  top: BorderSide(
                    color: AppColors.outlineVariant.withOpacity(0.4),
                  ),
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (skills.isNotEmpty) ...[
                      _buildPaginationRow(lastPage),
                      if (isActive) const SizedBox(height: 12),
                    ],
                    if (isActive)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          // Daftar dimuat ulang oleh MicroSkillProvider setelah simpan.
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MicroSkillDetailPage(
                                    availableTitles: provider.availableTitles),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text(
                            'Kumpul Tugas',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.card),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.psychology, size: 80, color: AppColors.outlineVariant),
          const SizedBox(height: 16),
          Text(
            'Belum ada tugas Mikro Skill',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.outline),
          ),
          const SizedBox(height: 8),
          Text(
            'Materi/Tugas yang sudah dikerjakan akan tampil di sini',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.outlineVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard(Map<String, dynamic> item) {
    final title = item['judul_micro'] ?? 'Tugas Mikro Skill';
    final desc = item['deskripsi'] ?? 'Rekomendasi untuk dikerjakan';

    return Container(
      width: 260,
      margin: const EdgeInsets.only(bottom: 4), // Small bottom margin for shadow
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.surfaceContainerHigh),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _hideRecommendation(title),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.outline.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 20, color: AppColors.outline),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            desc,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: AppColors.outline),
          ),
          const SizedBox(height: 12),
          const Spacer(),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () async {
                final link = item['link_micro'];
                if (link != null && link.toString().isNotEmpty) {
                  final uri = Uri.parse(link.toString());
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tidak dapat membuka link tersebut')),
                      );
                    }
                  }
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link tidak tersedia')),
                    );
                  }
                }
              },
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Buka Web'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                minimumSize: Size.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillCard(Map<String, dynamic> item) {
    final token = context.watch<AuthProvider>().token;
    final title = item['title'] ?? 'Tugas Mikro Skill';
    final status = item['status'] ?? 'pending';
    final id = item['id'] as int;
    final photoUrl =
        item['photo_url'] ?? item['bukti_tugas'] ?? item['file_url'];

    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case 'approved':
        statusColor = AppColors.secondary;
        statusText = 'Selesai & Dinilai';
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
        statusColor = AppColors.error;
        statusText = 'Perlu Perbaikan';
        statusIcon = Icons.error;
        break;
      default:
        statusColor = AppColors.outline;
        statusText = 'Menunggu Penilaian';
        statusIcon = Icons.hourglass_empty;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.surfaceContainerHigh),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              if (context.watch<AuthProvider>().isInternActive)
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_vert, size: 20, color: AppColors.outline),
                onSelected: (value) async {
                  if (value == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MicroSkillDetailPage(
                          existingSubmission: item,
                          availableTitles:
                              context.read<MicroSkillProvider>().availableTitles,
                        ),
                      ),
                    );
                  } else if (value == 'delete') {
                    _deleteSkill(id);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 18, color: AppColors.error),
                        SizedBox(width: 8),
                        Text('Hapus', style: TextStyle(color: AppColors.error)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (status != 'approved')
            Container(
              margin: const EdgeInsets.only(top: 4, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 12, color: statusColor),
                  const SizedBox(width: 4),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
          if (photoUrl != null && token != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Image.network(
                ApiConstants.secureUrl(photoUrl.toString()),
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
                headers: {'Authorization': 'Bearer $token'},
                errorBuilder: (context, error, stackTrace) => Container(
                  width: double.infinity,
                  height: 130,
                  color: AppColors.surfaceContainerLow,
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image,
                          size: 36, color: AppColors.outline),
                      SizedBox(height: 4),
                      Text(
                        'Gambar bukti tugas tidak dapat dimuat',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.outline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (item['description'] != null) ...[
            Text(
              item['description'],
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, color: AppColors.outline),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaginationRow(int lastPage) {
    final provider = context.read<MicroSkillProvider>();
    final currentPage = provider.currentPage;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Halaman $currentPage / $lastPage',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.outline,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPageArrow(Icons.chevron_left_rounded, currentPage > 1, () {
              if (currentPage > 1) {
                provider.goToPage(currentPage - 1);
              }
            }),
            const SizedBox(width: 4),
            Builder(
              builder: (context) {
                List<Widget> buttons = [];
                final pagesToShow = <int>{1, currentPage, lastPage}.toList()..sort();
                for (int i = 0; i < pagesToShow.length; i++) {
                  final pageNum = pagesToShow[i];
                  if (i > 0 && pageNum - pagesToShow[i - 1] > 1) {
                    buttons.add(
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          '..',
                          style: TextStyle(
                            color: AppColors.outline,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }
                  buttons.add(
                    GestureDetector(
                      onTap: () {
                        if (currentPage != pageNum) {
                          provider.goToPage(pageNum);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _buildPageNumButton('$pageNum', currentPage == pageNum),
                      ),
                    ),
                  );
                }
                return Row(mainAxisSize: MainAxisSize.min, children: buttons);
              },
            ),
            const SizedBox(width: 4),
            _buildPageArrow(Icons.chevron_right_rounded, currentPage < lastPage, () {
              if (currentPage < lastPage) {
                provider.goToPage(currentPage + 1);
              }
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildPageNumButton(String num, bool isActive) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : Colors.transparent,
        border: isActive
            ? null
            : Border.all(color: AppColors.outlineVariant.withOpacity(0.6)),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        num,
        style: TextStyle(
          color: isActive ? Colors.white : AppColors.onSurface,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildPageArrow(IconData icon, bool isEnabled, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isEnabled
                ? Colors.transparent
                : AppColors.surfaceContainerLow.withOpacity(0.5),
            border: Border.all(
              color: isEnabled
                  ? AppColors.outlineVariant
                  : AppColors.outlineVariant.withOpacity(0.4),
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isEnabled
                ? AppColors.onSurface
                : AppColors.outline.withOpacity(0.4),
          ),
        ),
      ),
    );
  }
}
