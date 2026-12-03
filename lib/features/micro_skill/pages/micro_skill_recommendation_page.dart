import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/theme/app_theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final recommendations = context.watch<MicroSkillProvider>().allRecommendations;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Semua Rekomendasi'),
        backgroundColor: AppColors.surfaceContainerLowest,
      ),
      body: recommendations.isEmpty
          ? Center(
              child: Text(
                'Belum ada rekomendasi tugas',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.outline),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: recommendations.length,
              itemBuilder: (context, index) {
                final rec = recommendations[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: _buildRecommendationCard(context, rec),
                );
              },
            ),
    );
  }

  Widget _buildRecommendationCard(BuildContext context, Map<String, dynamic> item) {
    final title = item['judul_micro'] ?? 'Tugas Mikro Skill';
    final desc = item['deskripsi'] ?? 'Rekomendasi untuk dikerjakan';
    final isDone = context.watch<MicroSkillProvider>().isRecommendationDone(title);

    return Container(
      width: double.infinity,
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
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _toggleRecommendation(context, title),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDone ? Colors.green : AppColors.outline.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check, size: 20, color: isDone ? Colors.white : AppColors.outline),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            desc,
            style: const TextStyle(fontSize: 14, color: AppColors.outline),
          ),
          const SizedBox(height: 16),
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
}
