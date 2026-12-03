import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants.dart';
import '../../../../models/sharing_session.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../providers/sharing_session_provider.dart';
import 'sharing_session_edit_page.dart';

class SharingSessionDetailPage extends StatefulWidget {
  final int sessionId;
  final SharingSession session;

  const SharingSessionDetailPage({
    super.key,
    required this.sessionId,
    required this.session,
  });

  @override
  State<SharingSessionDetailPage> createState() => _SharingSessionDetailPageState();
}

class _SharingSessionDetailPageState extends State<SharingSessionDetailPage> {
  /// Versi terbaru dari provider (ikut berubah setelah diedit), atau data awal
  /// yang dikirim dari halaman daftar.
  SharingSession get _session =>
      context.watch<SharingSessionProvider>().sessionById(widget.sessionId) ?? widget.session;

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMMM yyyy', 'id').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  Future<void> _launchUrl(String? urlString) async {
    if (urlString == null || urlString.isEmpty) return;
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      debugPrint('Could not launch $url');
    }
  }

  /// Hasil edit langsung tersimpan di [SharingSessionProvider], jadi halaman
  /// ini otomatis menampilkan data terbaru.
  void _navigateToEdit() {
    final session =
        context.read<SharingSessionProvider>().sessionById(widget.sessionId) ?? widget.session;
    Navigator.push<SharingSession>(
      context,
      MaterialPageRoute(
        builder: (context) => SharingSessionEditPage(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    const tone = AppTone.sharing;
    final canEdit = session.isSpeaker || session.isModerator;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Sharing Session')),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: _navigateToEdit,
              icon: const Icon(Icons.edit_rounded),
              label: Text(session.isSpeaker ? 'Lengkapi Materi' : 'Upload Dokumentasi'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          MHero.tone(
            tone,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    MBadge(
                      text: '${_formatDate(session.sessionDate)} • ${session.startTime ?? '-'} WITA',
                      icon: Icons.schedule_rounded,
                      background: Colors.white,
                      foreground: tone.fg,
                    ),
                    if (session.isSpeaker) MBadge.tone('Anda Pemateri', AppTone.blue, icon: Icons.mic_rounded),
                    if (session.isModerator) MBadge.tone('Anda Moderator', AppTone.violet, icon: Icons.support_agent_rounded),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  session.title ?? 'Materi Belum Diisi',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.3, color: Color(0xFF0F172A)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (session.documentationPhotoUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Image.network(
                ApiConstants.secureUrl(session.documentationPhotoUrl!),
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 160,
                  color: AppColors.row,
                  child: const Icon(Icons.image_not_supported_outlined, size: 40, color: AppColors.outlineVariant),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          MCard(
            icon: Icons.info_outline_rounded,
            tone: tone,
            title: 'Informasi Sesi',
            child: Column(
              children: [
                _buildInfoRow(Icons.calendar_today_rounded, 'Tanggal', _formatDate(session.sessionDate)),
                _buildInfoRow(Icons.schedule_rounded, 'Waktu', '${session.startTime ?? '-'} WITA'),
                _buildInfoRow(Icons.location_on_rounded, 'Lokasi', session.location ?? '-'),
                _buildInfoRow(Icons.mic_rounded, 'Pemateri', session.speakerName ?? '-'),
                _buildInfoRow(Icons.support_agent_rounded, 'Moderator', session.moderatorName ?? '-', last: true),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MCard(
            icon: Icons.description_outlined,
            tone: AppTone.blue,
            title: 'Deskripsi Materi',
            child: Text(
              session.description ?? 'Tidak ada deskripsi',
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155), height: 1.6),
            ),
          ),
          if (session.evaluationFormLink != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _launchUrl(session.evaluationFormLink),
              icon: const Icon(Icons.fact_check_rounded),
              label: const Text('Isi Form Evaluasi'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTone.sharing.icon),
          const SizedBox(width: 12),
          SizedBox(
            width: 82,
            child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.outline)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
