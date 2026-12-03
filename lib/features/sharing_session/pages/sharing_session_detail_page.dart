import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants.dart';
import '../../../models/sharing_session.dart';
import '../../../shared/theme/app_theme.dart';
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
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Detail Sharing Session'),
      ),
      floatingActionButton: (_session.isSpeaker || _session.isModerator)
          ? FloatingActionButton.extended(
              onPressed: _navigateToEdit,
              icon: const Icon(Icons.edit),
              label: const Text('Edit'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_session.documentationPhotoUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  ApiConstants.secureUrl(_session.documentationPhotoUrl!),
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: double.infinity,
                    height: 200,
                    color: Colors.grey[300],
                    child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                  ),
                ),
              ),
            if (_session.documentationPhotoUrl != null) const SizedBox(height: 16),
            
            Text(
              _session.title ?? 'Tanpa Judul',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildInfoRow(Icons.calendar_today, 'Tanggal', _formatDate(_session.sessionDate)),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.access_time, 'Waktu', _session.startTime ?? '-'),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.location_on, 'Lokasi', _session.location ?? '-'),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.person, 'Pemateri', _session.speakerName ?? '-'),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.person_outline, 'Moderator', _session.moderatorName ?? '-'),
            
            const SizedBox(height: 24),
            const Text(
              'Deskripsi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _session.description ?? 'Tidak ada deskripsi',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.outline,
                height: 1.5,
              ),
            ),
            
            const SizedBox(height: 32),
            if (_session.evaluationFormLink != null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _launchUrl(_session.evaluationFormLink),
                  icon: const Icon(Icons.link),
                  label: const Text('Isi Form Evaluasi'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.outline,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
