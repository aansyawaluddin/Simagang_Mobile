import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../../../auth/providers/auth_provider.dart';
import '../providers/attendance_history_provider.dart';

class HistoryScreen extends StatefulWidget {
  final Function(int)? onNavigate;

  const HistoryScreen({super.key, this.onNavigate});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _tone = AppTone.attendance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchHistory());
  }

  /// Muat halaman [page] (default: halaman aktif) dan tampilkan error bila gagal.
  Future<void> _fetchHistory({int? page}) async {
    try {
      final provider = context.read<AttendanceHistoryProvider>();
      if (page != null && page != provider.currentPage) {
        await provider.goToPage(page);
      } else {
        await provider.fetchHistory(page: page);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat history: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final history = context.watch<AttendanceHistoryProvider>();
    final records = history.records;
    final summary = history.summary;
    final token = auth.token;

    String value(String key) => summary[key]?.toString() ?? '-';
    int n(String key) => int.tryParse(summary[key]?.toString() ?? '') ?? 0;
    final total = n('hadir') + n('izin') + n('sakit') + n('alfa');
    double pct(String key) => total == 0 ? 0 : n(key) / total;

    // Dibuka dari tab: tanpa tombol kembali. Dibuka dari dashboard: ada tombol kembali.
    final isTab = widget.onNavigate != null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !isTab,
        titleSpacing: isTab ? 16 : 0,
        title: const BrandTitle(),
        actions: [
          if (isTab)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: GestureDetector(
                onTap: () => widget.onNavigate?.call(5),
                child: CircleAvatar(
                  radius: 19,
                  backgroundColor: AppColors.heroBorder,
                  child: CircleAvatar(radius: 17, backgroundImage: NetworkImage(auth.avatarUrl())),
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetchHistory(page: 1),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MPageHeader(
              tone: _tone,
              icon: Icons.event_available_rounded,
              title: 'Riwayat Absensi',
              subtitle: 'Pantau kehadiran dan performa magang harian Anda.',
              bottom: isTab
                  ? SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => widget.onNavigate?.call(0),
                        icon: const Icon(Icons.how_to_reg_rounded, size: 18),
                        label: const Text('Absen Hari Ini'),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            _grid([
              MTile(tone: AppTone.green, icon: Icons.event_available_rounded, value: value('hadir'), label: 'Hadir', progress: pct('hadir')),
              MTile(tone: AppTone.amber, icon: Icons.assignment_late_rounded, value: value('izin'), label: 'Izin', progress: pct('izin')),
              MTile(tone: AppTone.rose, icon: Icons.medical_services_rounded, value: value('sakit'), label: 'Sakit', progress: pct('sakit')),
              MTile(tone: AppTone.slate, icon: Icons.person_off_rounded, value: value('alfa'), label: 'Tidak Hadir', progress: pct('alfa')),
            ]),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.list_alt_rounded,
              tone: _tone,
              title: 'Data Absensi',
              subtitle: 'Halaman ${history.currentPage} dari ${history.lastPage}',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (history.isLoading && records.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (records.isEmpty)
                    const MEmpty(
                      icon: Icons.event_busy_rounded,
                      title: 'Belum ada riwayat absensi',
                      subtitle: 'Riwayat akan muncul setelah Anda melakukan absensi.',
                    )
                  else
                    for (var i = 0; i < records.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _buildRecord(records[i], token),
                    ],
                  const SizedBox(height: 14),
                  MPagination(
                    currentPage: history.currentPage,
                    lastPage: history.lastPage,
                    onPageChanged: (page) => _fetchHistory(page: page),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(List<Widget> children) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
      rows.add(Row(
        children: [
          Expanded(child: children[i]),
          const SizedBox(width: 12),
          Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
        ],
      ));
    }
    return Column(children: rows);
  }

  Widget _buildRecord(Map<String, dynamic> record, String? token) {
    final dateStr = record['date']?.toString() ?? '';
    final dateObj = DateTime.tryParse(dateStr);
    final photoCheckIn = record['photo_path'];
    final photoCheckOut = record['photo_checkout'];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.row,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.rowBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: [
                    Text(
                      dateObj != null ? DateFormat('dd').format(dateObj) : '--',
                      style: monoStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      dateObj != null ? DateFormat('MMM', 'id').format(dateObj).toUpperCase() : '',
                      style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.outline),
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
                      dateObj != null ? DateFormat('EEEE, dd MMM yyyy', 'id').format(dateObj) : dateStr,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.login_rounded, size: 13, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(formatToWita(record['check_in']), style: monoStyle(fontSize: 11.5, color: AppColors.onSurface)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.logout_rounded, size: 13, color: Color(0xFF4F46E5)),
                            const SizedBox(width: 4),
                            Text(formatToWita(record['check_out']), style: monoStyle(fontSize: 11.5, color: AppColors.outline)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              MBadge.status(record['status']?.toString() ?? 'alfa'),
            ],
          ),
          if (token != null && (photoCheckIn != null || photoCheckOut != null)) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (photoCheckIn != null) _buildPhotoThumbnail(photoCheckIn.toString(), 'Masuk', token),
                if (photoCheckIn != null && photoCheckOut != null) const SizedBox(width: 8),
                if (photoCheckOut != null) _buildPhotoThumbnail(photoCheckOut.toString(), 'Keluar', token),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhotoThumbnail(String path, String label, String token) {
    final url = '${ApiConstants.baseUrl}/attendance/photo/${path.split('/').last}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            url,
            headers: {'Authorization': 'Bearer $token'},
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 56,
              height: 56,
              color: AppColors.surfaceContainer,
              child: const Icon(Icons.broken_image_outlined, size: 20, color: AppColors.outlineVariant),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.outline)),
      ],
    );
  }
}
