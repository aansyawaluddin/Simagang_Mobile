import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../profile/widgets/profile_avatar_button.dart';
import '../../../../core/constants.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../../../auth/providers/auth_provider.dart';
import '../providers/logbook_provider.dart';
import 'logbook_form_page.dart';

class LogbookPage extends StatefulWidget {
  const LogbookPage({super.key});

  @override
  State<LogbookPage> createState() => _LogbookPageState();
}

class _LogbookPageState extends State<LogbookPage> {
  static const _tone = AppTone.logbook;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchLogbooks());
  }

  Future<void> _deleteLogbook(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Logbook'),
        content: const Text('Apakah Anda yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await context.read<LogbookProvider>().deleteLogbook(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logbook berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus logbook: $e')),
        );
      }
    }
  }

  Future<void> _fetchLogbooks() async {
    try {
      await context.read<LogbookProvider>().fetchLogbooks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat logbook: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = context.watch<AuthProvider>().isInternActive;
    final provider = context.watch<LogbookProvider>();
    final logbooks = provider.logbooks;
    final paginatedLogbooks = provider.paginatedLogbooks;
    final drafts = logbooks.where((e) => e['is_synced'] == false).length;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: const BrandTitle(),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded, color: AppColors.outline),
            onPressed: _fetchLogbooks,
            tooltip: 'Sinkronisasi',
          ),
          const SizedBox(width: 4),
          const ProfileAvatarButton(fallbackName: 'Peserta'),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchLogbooks,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MPageHeader(
              tone: _tone,
              icon: Icons.menu_book_rounded,
              title: 'Logbook Harian',
              subtitle: 'Catat kegiatan magang Anda setiap hari.',
              trailing: provider.hasLoaded ? MBadge.tone('${logbooks.length} catatan', _tone) : null,
              bottom: isActive
                  ? SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        // Daftar dimuat ulang oleh LogbookProvider setelah simpan.
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const LogbookFormPage()),
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Isi Logbook'),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
                      ),
                    )
                  : null,
            ),
            if (drafts > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E0),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: const Color(0xFFFBD9A0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_upload_outlined, size: 18, color: Color(0xFF9A4A07)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$drafts catatan tersimpan sebagai draft offline dan akan dikirim otomatis saat online.',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF9A4A07), height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (provider.isLoading || !provider.hasLoaded)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (logbooks.isEmpty)
              const MCard(
                child: MEmpty(
                  icon: Icons.menu_book_rounded,
                  title: 'Belum ada logbook',
                  subtitle: 'Silakan tambah catatan harian Anda.',
                ),
              )
            else ...[
              for (var i = 0; i < paginatedLogbooks.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _buildLogbookCard(paginatedLogbooks[i]),
              ],
              const SizedBox(height: 18),
              MPagination(
                currentPage: provider.currentPage,
                lastPage: provider.lastPage,
                onPageChanged: provider.goToPage,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLogbookCard(Map<String, dynamic> item) {
    final auth = context.watch<AuthProvider>();
    final token = auth.token;
    final date = DateTime.tryParse(item['date'] ?? '') ?? DateTime.now();
    final activity = item['activity'] ?? 'Tidak ada aktivitas';
    final isSynced = item['is_synced'] ?? true; // Default true bila data dari API

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: AppShadow.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: _tone.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _tone.line),
                  ),
                  child: Column(
                    children: [
                      Text(DateFormat('dd').format(date), style: monoStyle(fontSize: 16, color: _tone.fg)),
                      Text(
                        DateFormat('MMM', 'id').format(date).toUpperCase(),
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: _tone.fg),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, dd MMMM yyyy', 'id').format(date),
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 4),
                      isSynced
                          ? MBadge.tone('Tersinkron', AppTone.green, icon: Icons.cloud_done_rounded)
                          : MBadge.tone('Draft Offline', AppTone.slate, icon: Icons.cloud_upload_outlined),
                    ],
                  ),
                ),
                if (item['id'] != null && isSynced && auth.isInternActive)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.outline),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (value) {
                      if (value == 'edit') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => LogbookFormPage(initialData: item)),
                        );
                      } else if (value == 'delete') {
                        _deleteLogbook(item['id'] as int);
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
          if (item['photo_url'] != null && token != null)
            Image.network(
              ApiConstants.secureUrl(item['photo_url']),
              width: double.infinity,
              height: 190,
              fit: BoxFit.cover,
              headers: {'Authorization': 'Bearer $token'},
              errorBuilder: (context, error, stackTrace) {
                debugPrint('[Logbook] Gagal memuat foto: ${item['photo_url']}');
                debugPrint('[Logbook] Error: $error');
                return Container(
                  width: double.infinity,
                  height: 120,
                  color: AppColors.row,
                  child: const Center(
                    child: Icon(Icons.broken_image_outlined, size: 36, color: AppColors.outlineVariant),
                  ),
                );
              },
            )
          else
            const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Text(
              activity,
              style: const TextStyle(fontSize: 13.5, height: 1.55, color: Color(0xFF334155)),
            ),
          ),
        ],
      ),
    );
  }
}
