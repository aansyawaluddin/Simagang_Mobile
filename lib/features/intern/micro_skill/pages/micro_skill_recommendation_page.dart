import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../providers/micro_skill_provider.dart';

class MicroSkillRecommendationPage extends StatelessWidget {
  const MicroSkillRecommendationPage({super.key});

  Future<void> _toggleRecommendation(BuildContext context, String title) async {
    final isMarked = await context.read<MicroSkillProvider>().toggleRecommendationDone(title);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isMarked ? 'Tugas ditandai selesai' : 'Tanda selesai dibatalkan')),
      );
    }
  }

  Future<void> _openLink(BuildContext context, dynamic link) async {
    if (link != null && link.toString().isNotEmpty) {
      final uri = Uri.parse(link.toString());
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka link tersebut')),
        );
      }
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link tidak tersedia')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MicroSkillProvider>();
    final recommendations = provider.allRecommendations;
    final done = recommendations.where((r) => provider.isRecommendationDone(r['judul_micro'] ?? 'Tugas Mikro Skill')).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Semua Rekomendasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          MPageHeader(
            tone: AppTone.amber,
            icon: Icons.lightbulb_rounded,
            title: 'Rekomendasi Materi',
            subtitle: 'Tandai materi yang sudah Anda kerjakan.',
            trailing: recommendations.isEmpty ? null : MBadge.tone('$done/${recommendations.length} selesai', AppTone.amber),
          ),
          const SizedBox(height: 16),
          if (recommendations.isEmpty)
            const MCard(
              child: MEmpty(icon: Icons.lightbulb_outline_rounded, title: 'Belum ada rekomendasi tugas'),
            )
          else
            for (var i = 0; i < recommendations.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _buildRecommendationCard(context, recommendations[i]),
            ],
        ],
      ),
    );
  }

  Widget _buildRecommendationCard(BuildContext context, Map<String, dynamic> item) {
    final title = item['judul_micro'] ?? 'Tugas Mikro Skill';
    final desc = item['deskripsi'] ?? 'Rekomendasi untuk dikerjakan';
    final isDone = context.watch<MicroSkillProvider>().isRecommendationDone(title);
    final tone = isDone ? AppTone.green : AppTone.orange;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: isDone ? AppTone.green.line : AppColors.cardBorder),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MIconChip(icon: isDone ? Icons.task_alt_rounded : Icons.school_rounded, tone: tone, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text(desc, style: const TextStyle(fontSize: 12.5, color: AppColors.outline, height: 1.45)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _toggleRecommendation(context, title),
                  icon: Icon(isDone ? Icons.undo_rounded : Icons.check_rounded, size: 16),
                  label: Text(isDone ? 'Batalkan' : 'Tandai Selesai'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDone ? AppColors.outline : AppColors.secondary,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openLink(context, item['link_micro']),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Buka Materi'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
